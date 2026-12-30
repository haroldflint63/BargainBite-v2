import 'package:latlong2/latlong.dart';

import '../data/bb_state.dart';
import '../data/campus_time.dart';
import '../widgets/data_kind.dart';
import 'campus_map.dart';
import 'route_finder.dart';
import 'shade.dart';
import 'sun.dart';

/// Sunlight for a route, and where the number comes from.
typedef SunlightSource = ({Sunlight light, DataKind kind, String source});

/// Works out shade and routes for one time of day, and keeps the last answers.
class WalkPlanner {
  WalkPlanner(this.map);

  final CampusMap map;

  ShadeGrid? _shade;
  int? _shadeSlot;

  /// Shadows move slowly, so times within ten minutes share a map.
  ShadeGrid shadeAt(DateTime campusTime) {
    final slot = campusTime.millisecondsSinceEpoch ~/ 600000;
    if (slot != _shadeSlot) {
      _shadeSlot = slot;
      _shade = ShadeGrid(map, sunAt(campusTime));
    }
    return _shade!;
  }

  static SunPosition sunAt(DateTime campusTime) =>
      SunPosition.at(campusToUtc(campusTime), 34.24, -118.53);

  /// The satellite's reading when it covers [time], otherwise the forecast.
  static SunlightSource? sunlightAt(BBAppState state, DateTime time) {
    final reading = state.conditions.sunlight;
    final seen = reading?.value.lastOrNull;
    if (seen != null && time.difference(seen.time).inMinutes.abs() <= 90) {
      return (
        light: (direct: seen.direct, diffuse: seen.diffuse),
        kind: reading!.kind,
        source: reading.source,
      );
    }
    final now = state.now();
    if (!sameDay(time, now)) return null;
    final hour = state.forecast?.at(time.hour);
    if ((hour?.sunlight, hour?.directBeam)
        case (final double total, final double beam)) {
      // The beam is measured facing the sun. On level ground it is spread out.
      final direct = (beam * sunAt(time).levelShare).clamp(0, total).toDouble();
      return (
        light: (direct: direct, diffuse: total - direct),
        kind: DataKind.forecast,
        source: 'Open-Meteo',
      );
    }
    return null;
  }

  Map<RouteChoice, WalkingRoute?> routes(
      BBAppState state, LatLng from, LatLng to, DateTime time) {
    final finder = RouteFinder(map, shadeAt(time),
        sunlight: sunlightAt(state, time)?.light);
    return {
      for (final choice in RouteChoice.values)
        choice: finder.find(from, to, choice),
    };
  }
}
