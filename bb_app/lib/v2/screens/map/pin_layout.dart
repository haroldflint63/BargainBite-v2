import 'dart:math';

import 'package:latlong2/latlong.dart';

const _metersPerDegree = 111320.0;

/// Moves [points] apart until none are closer than [gapMeters], so that venues
/// sharing a building each get a pin that can be seen and tapped.
///
/// Pins far from others do not move. Directions use the real position.
List<LatLng> spreadPins(List<LatLng> points, {required double gapMeters}) {
  if (points.isEmpty) return const [];
  final origin = points.first;
  final lngScale = _metersPerDegree * cos(origin.latitudeInRad);
  final flat = [
    for (final p in points)
      Point(
        (p.longitude - origin.longitude) * lngScale,
        (p.latitude - origin.latitude) * _metersPerDegree,
      ),
  ];

  for (var pass = 0; pass < 200; pass++) {
    var moved = false;
    for (var i = 0; i < flat.length; i++) {
      for (var j = i + 1; j < flat.length; j++) {
        final delta = flat[j] - flat[i];
        final distance = delta.magnitude;
        if (distance >= gapMeters - 0.5) continue;
        moved = true;
        // Points in the same spot have no direction, so pick one per pair.
        final angle =
            distance < 0.01 ? (i * 7 + j) * 2.4 : atan2(delta.y, delta.x);
        final push = (gapMeters - distance) / 2;
        final step = Point(cos(angle) * push, sin(angle) * push);
        flat[i] -= step;
        flat[j] += step;
      }
    }
    if (!moved) break;
  }

  return [
    for (final p in flat)
      LatLng(
        origin.latitude + p.y / _metersPerDegree,
        origin.longitude + p.x / lngScale,
      ),
  ];
}
