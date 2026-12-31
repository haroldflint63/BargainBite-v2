import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/csun_data.dart';

/// The pins of the map. Where places share a building, their pins are moved
/// apart on the screen, at every zoom, so that a finger can hit each of them.
class VenuePins extends StatelessWidget {
  const VenuePins(this.pins, {super.key, this.selected});

  final Map<CsunVenue, Widget> pins;

  /// Drawn last, exactly where the place is.
  final CsunVenue? selected;

  /// A finger-sized target.
  static const size = 44.0;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final spots = spreadPins(
        [for (final v in pins.keys) camera.projectAtZoom(_place(v))],
        gap: size);
    return MarkerLayer(markers: [
      for (final (i, MapEntry(key: venue, value: pin)) in pins.entries.indexed)
        if (venue != selected)
          _marker(venue, camera.unprojectAtZoom(spots[i]), pin),
      if (selected case final venue?)
        if (pins[venue] case final pin?) _marker(venue, _place(venue), pin),
    ]);
  }

  static LatLng _place(CsunVenue venue) => LatLng(venue.lat, venue.lng);

  /// Leaves room for a price below the pin.
  static Marker _marker(CsunVenue venue, LatLng point, Widget pin) => Marker(
        key: ValueKey(venue.id),
        point: point,
        width: size + 20,
        height: size + 20,
        child: pin,
      );
}

/// Moves [points] apart until none are closer than [gap]. Points far from
/// others do not move.
List<Offset> spreadPins(List<Offset> points, {required double gap}) {
  final spots = [...points];
  for (var pass = 0; pass < 200; pass++) {
    var moved = false;
    for (var i = 0; i < spots.length; i++) {
      for (var j = i + 1; j < spots.length; j++) {
        final between = spots[j] - spots[i];
        final distance = between.distance;
        if (distance >= gap - 0.5) continue;
        moved = true;
        // Points in the same spot have no direction, so pick one per pair.
        final angle = distance < 0.01 ? (i * 7 + j) * 2.4 : between.direction;
        final step = Offset.fromDirection(angle, (gap - distance) / 2);
        spots[i] -= step;
        spots[j] += step;
      }
    }
    if (!moved) break;
  }
  return spots;
}
