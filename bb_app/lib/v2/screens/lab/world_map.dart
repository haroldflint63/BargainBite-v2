import 'dart:math';

import 'package:flutter/material.dart';

import '../../satellite/imaging_passes.dart';
import '../../satellite/orbit.dart';
import '../../theme/bb_theme.dart';

/// The whole Earth in one picture, with the satellites and the path of one of
/// them. The picture is NASA's Blue Marble, saved in the app.
class WorldMap extends StatelessWidget {
  const WorldMap({
    super.key,
    required this.orbits,
    required this.selected,
    required this.time,
  });

  static const trackMinutes = 100;

  final Map<ImagingSatellite, Orbit> orbits;
  final ImagingSatellite selected;
  final DateTime time;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(BBTokens.r16),
        child: AspectRatio(
          aspectRatio: 2,
          child: ExcludeSemantics(
            child: CustomPaint(
              foregroundPainter: _Overlay(orbits, selected, time),
              child: Image.asset('assets/campus/world.webp', fit: BoxFit.fill),
            ),
          ),
        ),
      );
}

class _Overlay extends CustomPainter {
  _Overlay(this.orbits, this.selected, this.time);

  final Map<ImagingSatellite, Orbit> orbits;
  final ImagingSatellite selected;
  final DateTime time;

  // The picture is dark in both themes, so these do not change with it.
  static const _path = Color(0xFFFFD166);
  static const _kmPerDegree = 111.32;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(GroundPoint p) => Offset(
          (p.longitude + 180) / 360 * size.width,
          (90 - p.latitude) / 180 * size.height,
        );

    final orbit = orbits[selected];
    if (orbit != null) {
      final path = Path();
      Offset? last;
      for (var half = 0; half <= WorldMap.trackMinutes * 2; half++) {
        final p = orbit.over(time.add(Duration(seconds: half * 30)));
        if (p == null) break;
        final point = at(p);
        // The path leaves one side of the map and comes back on the other.
        if (last == null || (point.dx - last.dx).abs() > size.width / 2) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
        last = point;
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = _path.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          // As wide as the picture that the camera takes, at the equator.
          ..strokeWidth =
              max(2, selected.widthKm / _kmPerDegree / 360 * size.width),
      );
    }

    _dot(canvas, size, at(campusPoint), 'CSUN', BBTokens.csunRed, 5);
    for (final MapEntry(key: satellite, value: orbit) in orbits.entries) {
      final p = orbit.over(time);
      if (p == null) continue;
      final chosen = satellite == selected;
      _dot(
        canvas,
        size,
        at(p),
        chosen || size.width > 600 ? satellite.label : null,
        chosen ? _path : Colors.white,
        chosen ? 7 : 4,
      );
    }
  }

  void _dot(Canvas canvas, Size size, Offset at, String? label, Color color,
      double radius) {
    canvas
      ..drawCircle(at, radius + 2, Paint()..color = Colors.black)
      ..drawCircle(at, radius, Paint()..color = color);
    if (label == null) return;
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: BBText.caption.copyWith(
          color: Colors.white,
          shadows: const [Shadow(blurRadius: 4), Shadow(blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final right = at.dx + radius + 6;
    text.paint(
      canvas,
      Offset(
        right + text.width > size.width
            ? at.dx - radius - 6 - text.width
            : right,
        (at.dy - text.height / 2).clamp(0, size.height - text.height),
      ),
    );
    text.dispose();
  }

  @override
  bool shouldRepaint(_Overlay old) =>
      old.time != time || old.selected != selected || old.orbits != orbits;
}
