import 'dart:math';

import 'package:collection/collection.dart';
import 'package:latlong2/latlong.dart';

import 'campus_map.dart';
import 'shade.dart';

enum RouteChoice {
  fastest('Fastest'),
  shortest('Shortest'),
  shade('Most shade'),
  stepFree('Avoid steps');

  const RouteChoice(this.label);
  final String label;
}

/// Sunlight at walking height, in watts per square meter.
typedef Sunlight = ({double direct, double diffuse});

class WalkingRoute {
  const WalkingRoute({
    required this.points,
    required this.meters,
    required this.minutes,
    required this.shade,
    required this.steps,
    required this.checked,
    required this.sunDose,
  });

  final List<LatLng> points;
  final double meters;
  final double minutes;

  /// Estimated share in shade, from 0 to 1. Null when the sun is down.
  final double? shade;

  /// How many mapped stairways it uses.
  final int steps;

  /// The share that OpenStreetMap marks as wheelchair accessible. The rest is
  /// unknown, not inaccessible.
  final double checked;

  /// Sunlight that would land on the walker, in kilojoules per square meter.
  final double? sunDose;

  int get wholeMinutes => max(1, minutes.round());

  bool sameWayAs(WalkingRoute other) =>
      const ListEquality<LatLng>().equals(points, other.points);
}

/// Finds walks along mapped paths with the A* algorithm.
class RouteFinder {
  RouteFinder(this.map, this.shade, {this.sunlight});

  final CampusMap map;
  final ShadeGrid shade;

  /// Null when it is not known, and then [RouteChoice.shade] assumes a clear
  /// day.
  final Sunlight? sunlight;

  static const metersPerMinute = 80.0;

  /// Stairs are taken at half speed.
  static const _stepsFactor = 2.0;

  /// Shade blocks the direct beam and some of the sky.
  static const _skyInShade = 0.6;

  static const _clearDay = (direct: 700.0, diffuse: 100.0);

  /// Null when no path connects the two under this choice.
  WalkingRoute? find(LatLng from, LatLng to, RouteChoice choice) {
    final stepFree = choice == RouteChoice.stepFree;
    final start = map.nearest(from, stepFree: stepFree).node;
    final end = map.nearest(to, stepFree: stepFree).node;
    final light = sunlight ?? _clearDay;
    // The cheapest a meter can be, so the estimate never exceeds the real cost.
    final floor = choice == RouteChoice.shade ? _power(1, light) : 1.0;
    double ahead(int node) =>
        floor *
        sqrt(pow(map.x[node] - map.x[end], 2) +
            pow(map.y[node] - map.y[end], 2));

    final cost = List.filled(map.x.length, double.infinity);
    final arrivedBy = List.filled(map.x.length, -1);
    final done = List.filled(map.x.length, false);
    final open = PriorityQueue<(double, int)>((a, b) => a.$1.compareTo(b.$1));
    cost[start] = 0;
    open.add((ahead(start), start));
    while (open.isNotEmpty) {
      final node = open.removeFirst().$2;
      if (node == end) break;
      if (done[node]) continue;
      done[node] = true;
      for (final id in map.pathsAt[node]) {
        final path = map.paths[id];
        if (stepFree && !path.avoidsSteps) continue;
        final next = path.from == node ? path.to : path.from;
        final reached = cost[node] + _cost(path, choice, light);
        if (reached < cost[next]) {
          cost[next] = reached;
          arrivedBy[next] = id;
          open.add((reached + ahead(next), next));
        }
      }
    }
    if (cost[end] == double.infinity) return null;

    final route = <CampusPath>[];
    final nodes = [end];
    while (nodes.last != start) {
      final path = map.paths[arrivedBy[nodes.last]];
      route.add(path);
      nodes.add(path.from == nodes.last ? path.to : path.from);
    }
    return _describe(nodes.reversed.toList(), route.reversed.toList());
  }

  double _shadeOf(CampusPath p) =>
      shade.along(map.x[p.from], map.y[p.from], map.x[p.to], map.y[p.to]);

  static double _power(double shade, Sunlight light) => max(
      1,
      light.direct * (1 - shade) +
          light.diffuse * (1 - shade * (1 - _skyInShade)));

  double _cost(CampusPath p, RouteChoice choice, Sunlight light) {
    final effort = p.kind == PathKind.steps ? _stepsFactor : 1.0;
    return p.meters *
        switch (choice) {
          RouteChoice.fastest || RouteChoice.stepFree => effort,
          RouteChoice.shortest => 1,
          RouteChoice.shade => effort * _power(_shadeOf(p), light),
        };
  }

  WalkingRoute _describe(List<int> nodes, List<CampusPath> route) {
    var meters = 0.0, minutes = 0.0, shaded = 0.0, checked = 0.0, dose = 0.0;
    var steps = 0;
    CampusPath? last;
    for (final p in route) {
      final time = p.meters /
          metersPerMinute *
          (p.kind == PathKind.steps ? _stepsFactor : 1);
      final inShade = _shadeOf(p);
      meters += p.meters;
      minutes += time;
      shaded += p.meters * inShade;
      if (p.wheelchair ?? false) checked += p.meters;
      if (sunlight case final light?) {
        dose += time * 60 * _power(inShade, light);
      }
      if (p.kind == PathKind.steps && last?.kind != PathKind.steps) steps++;
      last = p;
    }
    final sunny = shade.sun.isUp;
    return WalkingRoute(
      points: [for (final n in nodes) map.node(n)],
      meters: meters,
      minutes: minutes,
      shade: sunny && meters > 0 ? shaded / meters : null,
      steps: steps,
      checked: meters == 0 ? 0 : checked / meters,
      sunDose: sunny && sunlight != null ? dose / 1000 : null,
    );
  }
}
