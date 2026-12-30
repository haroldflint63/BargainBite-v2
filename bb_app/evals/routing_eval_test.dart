// Measures shade and route finding on the whole campus: every building to
// every dining place, at three times of day.
//
//   flutter test evals/routing_eval_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/campus/campus_map.dart';
import 'package:bb_app/v2/campus/route_finder.dart';
import 'package:bb_app/v2/campus/shade.dart';
import 'package:bb_app/v2/campus/walk_planner.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

/// Sunlight on a clear September day.
const _light = (direct: 600.0, diffuse: 120.0);

void main() {
  test('routes from every building to every dining place', () {
    final map = CampusMap.fromJson(
        jsonDecode(File('assets/campus/campus.json').readAsStringSync())
            as Map<String, dynamic>);
    final shadeMs = <double>[];
    final routeMs = <double>[];
    final extraMinutes = <double>[];
    final sunSaved = <double>[];
    var different = 0, withoutSteps = 0, pairs = 0;

    double timed(void Function() work) {
      final clock = Stopwatch()..start();
      work();
      return clock.elapsedMicroseconds / 1000;
    }

    for (final hour in [9, 12, 16]) {
      final time = DateTime(2026, 9, 15, hour);
      late ShadeGrid shade;
      shadeMs.add(timed(() => shade = ShadeGrid(map, WalkPlanner.sunAt(time))));
      final finder = RouteFinder(map, shade, sunlight: _light);
      for (final building in CampusBuilding.values) {
        for (final venue in CsunDining.venues) {
          final from = LatLng(building.lat, building.lng);
          final to = LatLng(venue.lat, venue.lng);
          final routes = <RouteChoice, WalkingRoute?>{};
          for (final choice in RouteChoice.values) {
            routeMs.add(
                timed(() => routes[choice] = finder.find(from, to, choice)));
          }
          final fastest = routes[RouteChoice.fastest]!;
          final shadiest = routes[RouteChoice.shade]!;
          pairs++;
          if (routes[RouteChoice.stepFree] != null) withoutSteps++;
          if (fastest.sunDose! == 0) continue;
          if (!shadiest.sameWayAs(fastest)) {
            different++;
            extraMinutes.add(shadiest.minutes - fastest.minutes);
            sunSaved.add(1 - shadiest.sunDose! / fastest.sunDose!);
          }
        }
      }
    }
    T middle<T extends num>(List<T> v) => (v..sort())[v.length ~/ 2];
    double round(num v, [int digits = 2]) =>
        double.parse(v.toStringAsFixed(digits));
    final results = {
      'data': 'every campus building to every dining place, at 9 AM, noon and '
          '4 PM on 2026-09-15, in clear-sky sunlight',
      'measured_on': 'Dart VM on ${Platform.operatingSystem}, not a browser',
      'pairs': pairs,
      'routes': routeMs.length,
      'shade_grid_ms_slowest':
          round(shadeMs.reduce((a, b) => a > b ? a : b), 1),
      'route_ms_median': round(middle(routeMs)),
      'route_ms_slowest': round(routeMs.last, 1),
      'pairs_with_a_route_without_steps': withoutSteps,
      'pairs_where_the_shadiest_route_differs': different,
      'extra_minutes_median': round(middle(extraMinutes)),
      'extra_minutes_most': round(extraMinutes.last, 1),
      'estimated_sun_saved_median': round(middle(sunSaved)),
    };
    const pretty = JsonEncoder.withIndent('  ');
    File('evals/results/routing.json')
        .writeAsStringSync('${pretty.convert(results)}\n');
    print(pretty.convert(results));
    expect(withoutSteps, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
