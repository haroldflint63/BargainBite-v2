import 'dart:math';
import 'dart:typed_data';

import 'campus_map.dart';
import 'sun.dart';

/// Estimated shade on campus at one moment, on a grid of [cell]-meter squares.
///
/// Shadows come from building outlines, their heights and mapped trees. Many
/// heights are worked out from the number of floors, every tree is given the
/// same size, and hills, awnings and clouds are left out. So this is an
/// estimate, and the screens call it one.
class ShadeGrid {
  ShadeGrid(CampusMap map, this.sun)
      : columns = (map.x.reduce(max) / cell).ceil() + 1,
        rows = (map.y.reduce(max) / cell).ceil() + 1 {
    _dark = Uint8List(columns * rows);
    if (!sun.isUp) return;
    // Near sunrise and sunset shadows have no useful end.
    final slope = tan(max(sun.elevation, _lowestSun) * pi / 180);
    final away = (sun.azimuth + 180) * pi / 180;
    final east = sin(away) / slope;
    final north = cos(away) / slope;
    for (final b in map.buildings) {
      _castWalls(b.outline, east * b.height, north * b.height);
    }
    final crown = _circle(_crownRadius);
    for (var i = 0; i < map.trees.length; i += 2) {
      final tree = Float64List(crown.length);
      for (var j = 0; j < crown.length; j += 2) {
        tree[j] = map.trees[i] + crown[j] + east * _crownBase;
        tree[j + 1] = map.trees[i + 1] + crown[j + 1] + north * _crownBase;
      }
      const depth = _treeHeight - _crownBase;
      _castWalls(tree, east * depth, north * depth);
    }
  }

  static const cell = 3.0;
  static const _lowestSun = 5.0;

  // OpenStreetMap has no size for most trees here, so all get this one.
  static const _treeHeight = 8.0;
  static const _crownBase = 2.5;
  static const _crownRadius = 3.0;

  final SunPosition sun;
  final int columns;
  final int rows;
  late final Uint8List _dark;

  bool darkCell(int column, int row) => _dark[row * columns + column] == 1;

  bool isShaded(double x, double y) {
    if (!sun.isUp) return true;
    final c = x ~/ cell;
    final r = y ~/ cell;
    return c >= 0 && r >= 0 && c < columns && r < rows && darkCell(c, r);
  }

  /// The share of the line that is in shade, from 0 to 1.
  double along(double x1, double y1, double x2, double y2) {
    final length = sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));
    final samples = max(1, (length / cell).round());
    var shaded = 0;
    for (var i = 0; i < samples; i++) {
      final t = (i + 0.5) / samples;
      if (isShaded(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t)) shaded++;
    }
    return shaded / samples;
  }

  static Float64List _circle(double radius) => Float64List.fromList([
        for (var i = 0; i < 8; i++) ...[
          radius * cos(i * pi / 4),
          radius * sin(i * pi / 4),
        ],
      ]);

  /// The shadow of an upright shape: its outline, the outline moved to where
  /// the top's shadow lands, and the ground each wall sweeps in between.
  void _castWalls(Float64List outline, double dx, double dy) {
    _fill(outline);
    final moved = Float64List(outline.length);
    for (var i = 0; i < outline.length; i += 2) {
      moved[i] = outline[i] + dx;
      moved[i + 1] = outline[i + 1] + dy;
    }
    _fill(moved);
    for (var i = 0; i < outline.length; i += 2) {
      final j = (i + 2) % outline.length;
      _fill(Float64List.fromList([
        outline[i], outline[i + 1], //
        outline[j], outline[j + 1], //
        moved[j], moved[j + 1], //
        moved[i], moved[i + 1], //
      ]));
    }
  }

  /// Marks each cell whose middle is inside [shape].
  void _fill(Float64List shape) {
    var low = double.infinity;
    var high = double.negativeInfinity;
    for (var i = 1; i < shape.length; i += 2) {
      low = min(low, shape[i]);
      high = max(high, shape[i]);
    }
    final first = max(0, (low / cell - 0.5).ceil());
    final last = min(rows - 1, (high / cell - 0.5).floor());
    for (var row = first; row <= last; row++) {
      final y = (row + 0.5) * cell;
      final crossings = <double>[];
      for (var i = 0; i < shape.length; i += 2) {
        final j = (i + 2) % shape.length;
        final y1 = shape[i + 1];
        final y2 = shape[j + 1];
        if ((y1 <= y) == (y2 <= y)) continue;
        crossings.add(shape[i] + (y - y1) / (y2 - y1) * (shape[j] - shape[i]));
      }
      crossings.sort();
      for (var i = 0; i + 1 < crossings.length; i += 2) {
        final from = max(0, (crossings[i] / cell - 0.5).ceil());
        final to = min(columns - 1, (crossings[i + 1] / cell - 0.5).floor());
        if (to >= from) {
          _dark.fillRange(row * columns + from, row * columns + to + 1, 1);
        }
      }
    }
  }
}
