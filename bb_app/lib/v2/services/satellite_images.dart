import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// One satellite picture and the time it shows, in UTC.
typedef SatelliteFrame = ({DateTime time, Uint8List image});

/// Pictures from NASA GIBS, which is free and needs no key.
///
/// Southern California as the GOES-West weather satellite sees it: color by
/// day, infrared with city lights by night. A picture is published about an
/// hour after it is taken.
class SatelliteImages {
  SatelliteImages({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const west = -124.0, south = 31.0, east = -113.0, north = 38.0;
  static const aspectRatio = (east - west) / (north - south);

  /// A picture that is not published yet comes back as plain black, which
  /// packs into about 3 KB. A real one is 20 times that.
  static const _smallestRealImage = 12000;
  static const _step = Duration(minutes: 30);

  static Uri uriFor(DateTime utc) =>
      Uri.https('gibs.earthdata.nasa.gov', '/wms/epsg4326/best/wms.cgi', {
        'SERVICE': 'WMS',
        'VERSION': '1.1.1',
        'REQUEST': 'GetMap',
        'LAYERS': 'GOES-West_ABI_GeoColor',
        'STYLES': '',
        'SRS': 'EPSG:4326',
        'BBOX': '$west,$south,$east,$north',
        'WIDTH': '880',
        'HEIGHT': '560',
        'FORMAT': 'image/jpeg',
        'TIME': '${utc.toIso8601String().substring(0, 19)}Z',
      });

  Future<SatelliteFrame?> _load(DateTime utc) async {
    try {
      final response =
          await _client.get(uriFor(utc)).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200 ||
          response.bodyBytes.length < _smallestRealImage) {
        return null;
      }
      return (time: utc, image: response.bodyBytes);
    } catch (e) {
      debugPrint('[SatelliteImages] $e');
      return null;
    }
  }

  static DateTime _slot(DateTime utc) => DateTime.utc(
      utc.year, utc.month, utc.day, utc.hour, utc.minute ~/ 30 * 30);

  /// The newest picture from the last three hours, or null.
  Future<SatelliteFrame?> latest(DateTime utcNow) async {
    for (final group in const [
      [1, 2, 3, 4],
      [5, 6],
    ]) {
      final frames = await Future.wait(
          [for (final i in group) _load(_slot(utcNow).subtract(_step * i))]);
      if (frames.nonNulls.firstOrNull case final newest?) return newest;
    }
    return null;
  }

  /// The [count] pictures that end with [last], oldest first. Missing ones are
  /// left out.
  Future<List<SatelliteFrame>> before(SatelliteFrame last,
      {int count = 9}) async {
    final earlier = await Future.wait([
      for (var i = count - 1; i > 0; i--) _load(last.time.subtract(_step * i))
    ]);
    return [...earlier.nonNulls, last];
  }

  void dispose() => _client.close();
}
