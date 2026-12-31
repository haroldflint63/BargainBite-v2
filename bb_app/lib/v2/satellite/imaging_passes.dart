import 'dart:convert';

import 'package:flutter/services.dart';

import '../campus/sun.dart';
import '../services/open_data.dart';
import 'orbit.dart';

/// A public satellite that photographs land with a camera pointed straight
/// down. It sees a place when it passes within half its picture's width.
class ImagingSatellite {
  const ImagingSatellite(this.label, this.number, this.widthKm);

  final String label;

  /// Its number in the public satellite catalog.
  final int number;
  final double widthKm;

  static const all = [
    ImagingSatellite('Sentinel-2A', 40697, 290),
    ImagingSatellite('Sentinel-2B', 42063, 290),
    ImagingSatellite('Sentinel-2C', 60989, 290),
    ImagingSatellite('Landsat 8', 39084, 185),
    ImagingSatellite('Landsat 9', 49260, 185),
  ];
}

/// A time when a camera has a place in view by daylight.
typedef ImagingPass = ({
  ImagingSatellite satellite,
  DateTime time,
  double offsetKm,
  double elevation,
});

const campusPoint = GroundPoint(34.24, -118.53);

/// Finds when each satellite passes over [place], soonest first.
List<ImagingPass> imagingPasses(
  Map<ImagingSatellite, Orbit> orbits,
  DateTime from, {
  int days = 10,
  GroundPoint place = campusPoint,
}) {
  // These orbits cover about 800 km in two minutes, so no pass is missed.
  const step = Duration(minutes: 2);
  final passes = <ImagingPass>[];
  for (final MapEntry(key: satellite, value: orbit) in orbits.entries) {
    double distance(DateTime t) =>
        orbit.over(t)?.kmTo(place) ?? double.infinity;
    var before = distance(from.subtract(step));
    var here = distance(from);
    for (var t = from; t.difference(from).inDays < days; t = t.add(step)) {
      final after = distance(t.add(step));
      if (here <= before && here < after && here < 1500) {
        final time = _closest(distance, t.subtract(step), t.add(step));
        final offset = distance(time);
        final sun = SunPosition.at(time, place.latitude, place.longitude);
        if (offset <= satellite.widthKm / 2 && sun.isUp) {
          passes.add((
            satellite: satellite,
            time: time,
            offsetKm: offset,
            elevation: orbit.over(time)!.elevationFrom(place),
          ));
        }
      }
      before = here;
      here = after;
    }
  }
  return passes..sort((a, b) => a.time.compareTo(b.time));
}

/// Narrows down when [distance] is smallest, to within a second.
DateTime _closest(
    double Function(DateTime) distance, DateTime low, DateTime high) {
  while (high.difference(low).inMilliseconds > 1000) {
    final third = (high.difference(low).inMilliseconds) ~/ 3;
    final a = low.add(Duration(milliseconds: third));
    final b = high.subtract(Duration(milliseconds: third));
    distance(a) < distance(b) ? high = b : low = a;
  }
  return low;
}

/// The orbits saved in the app, and then newer ones if CelesTrak answers.
Stream<Map<ImagingSatellite, Orbit>> loadOrbits(OpenData data) async* {
  final rows =
      jsonDecode(await rootBundle.loadString('assets/campus/orbits.json'))
          as List;
  final saved = {
    for (final satellite in ImagingSatellite.all)
      for (final row in rows.cast<Map<String, dynamic>>())
        if (row['NORAD_CAT_ID'] == satellite.number)
          satellite: Orbit.fromJson(row)!,
  };
  yield saved;

  final found = await Future.wait([
    for (final satellite in ImagingSatellite.all)
      data
          .get(
        'orbit.${satellite.number}',
        Uri.https('celestrak.org', '/NORAD/elements/gp.php',
            {'CATNR': '${satellite.number}', 'FORMAT': 'JSON'}),
        // CelesTrak asks for no more than one download every two hours.
        freshFor: const Duration(hours: 12),
        keepFor: const Duration(days: 7),
      )
          .then((reply) {
        final json = reply?.json;
        return json is List ? Orbit.fromJson(json.firstOrNull) : null;
      }),
  ]);
  final newer = {
    for (final (i, orbit) in found.indexed)
      if (orbit != null &&
          orbit.epoch.isAfter(saved[ImagingSatellite.all[i]]!.epoch))
        ImagingSatellite.all[i]: orbit,
  };
  if (newer.isNotEmpty) yield {...saved, ...newer};
}
