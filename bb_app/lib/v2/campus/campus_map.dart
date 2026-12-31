import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

/// The campus as data: walking paths, building outlines and trees, from
/// OpenStreetMap. Built by `tools/campus/build.py`.
///
/// Positions are meters east (x) and north (y) of the south-west corner.
class CampusMap {
  CampusMap._({
    required this.x,
    required this.y,
    required this.paths,
    required this.buildings,
    required this.trees,
    required this.date,
  }) : pathsAt = List.generate(x.length, (_) => <int>[]) {
    for (final (i, p) in paths.indexed) {
      pathsAt[p.from].add(i);
      pathsAt[p.to].add(i);
    }
  }

  factory CampusMap.fromJson(Map<String, dynamic> json) {
    List<int> ints(String key) => (json[key] as List).cast<int>();
    final nodes = ints('nodes');
    final x = Float64List(nodes.length ~/ 2);
    final y = Float64List(nodes.length ~/ 2);
    for (var i = 0; i < x.length; i++) {
      y[i] = nodes[2 * i] * 1e-6 * metersLat;
      x[i] = nodes[2 * i + 1] * 1e-6 * _metersLng;
    }
    final edges = ints('edges');
    return CampusMap._(
      x: x,
      y: y,
      paths: [
        for (var i = 0; i < edges.length; i += 4)
          CampusPath(
            from: edges[i],
            to: edges[i + 1],
            kind: PathKind.values[edges[i + 2]],
            wheelchair: switch (edges[i + 3]) {
              1 => true,
              2 => false,
              _ => null
            },
            meters: _length(
                x[edges[i]] - x[edges[i + 1]], y[edges[i]] - y[edges[i + 1]]),
          ),
      ],
      buildings: [
        for (final b
            in (json['buildings'] as List).cast<Map<String, dynamic>>())
          CampusFootprint(
            height: (b['h'] as num).toDouble(),
            measured: b['est'] == null,
            outline: _points((b['p'] as List).cast<int>()),
          ),
      ],
      trees: _points(ints('trees')),
      date: json['date'] as String,
    );
  }

  static Future<CampusMap>? _loading;

  /// Reads the map that ships with the app. It is read once.
  static Future<CampusMap> load() => _loading ??= rootBundle
      .loadString('assets/campus/campus.json')
      .then((text) =>
          CampusMap.fromJson(jsonDecode(text) as Map<String, dynamic>));

  static const _south = 34.2335;
  static const _west = -118.5345;

  /// The length of one degree, the same as in `tools/campus/build.py`.
  static const metersLat = 110922.0;
  static final _metersLng = 111320.0 * cos(34.24 * pi / 180);

  static double _length(double dx, double dy) => sqrt(dx * dx + dy * dy);

  /// The file has latitude first. Here x, east, comes first.
  static Float64List _points(List<int> degrees) => Float64List.fromList([
        for (var i = 0; i < degrees.length; i += 2) ...[
          degrees[i + 1] * 1e-6 * _metersLng,
          degrees[i] * 1e-6 * metersLat,
        ],
      ]);

  final Float64List x;
  final Float64List y;
  final List<CampusPath> paths;

  /// Indexes into [paths] for each point.
  final List<List<int>> pathsAt;
  final List<CampusFootprint> buildings;

  /// x, y of each mapped tree.
  final Float64List trees;

  /// The day the OpenStreetMap data was taken.
  final String date;

  LatLng toLatLng(double x, double y) =>
      LatLng(_south + y / metersLat, _west + x / _metersLng);

  (double, double) toMeters(LatLng p) =>
      ((p.longitude - _west) * _metersLng, (p.latitude - _south) * metersLat);

  LatLng node(int i) => toLatLng(x[i], y[i]);

  /// The points that connect to most of campus without mapped steps.
  late final Set<int> _stepFree = () {
    var largest = <int>{};
    final seen = <int>{};
    for (var start = 0; start < x.length; start++) {
      if (!seen.add(start)) continue;
      final group = {start};
      final queue = [start];
      while (queue.isNotEmpty) {
        final node = queue.removeLast();
        for (final id in pathsAt[node]) {
          final path = paths[id];
          final next = path.from == node ? path.to : path.from;
          if (!path.avoidsSteps || !seen.add(next)) continue;
          group.add(next);
          queue.add(next);
        }
      }
      if (group.length > largest.length) largest = group;
    }
    return largest;
  }();

  /// The path point closest to [p], and how far away it is. With [stepFree],
  /// only points that can be reached without mapped steps count.
  ({int node, double meters}) nearest(LatLng p, {bool stepFree = false}) {
    final (px, py) = toMeters(p);
    var best = 0;
    var distance = double.infinity;
    for (var i = 0; i < x.length; i++) {
      if (stepFree && !_stepFree.contains(i)) continue;
      final d = _length(x[i] - px, y[i] - py);
      if (d < distance) (best, distance) = (i, d);
    }
    return (node: best, meters: distance);
  }
}

enum PathKind { path, steps, road }

class CampusPath {
  const CampusPath({
    required this.from,
    required this.to,
    required this.kind,
    required this.wheelchair,
    required this.meters,
  });

  final int from;
  final int to;
  final PathKind kind;

  /// Null when OpenStreetMap does not say.
  final bool? wheelchair;
  final double meters;

  /// False for steps and for paths marked as not wheelchair accessible.
  bool get avoidsSteps => kind != PathKind.steps && wheelchair != false;
}

class CampusFootprint {
  const CampusFootprint({
    required this.height,
    required this.measured,
    required this.outline,
  });

  final double height;

  /// False when the height is worked out from the number of floors.
  final bool measured;

  /// x, y of each corner.
  final Float64List outline;
}
