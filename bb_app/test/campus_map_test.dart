import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/campus/campus_map.dart';
import 'package:bb_app/v2/campus/route_finder.dart';
import 'package:bb_app/v2/campus/shade.dart';
import 'package:bb_app/v2/campus/sun.dart';
import 'package:bb_app/v2/data/campus_time.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

LatLng at(CampusBuilding b) => LatLng(b.lat, b.lng);

SunPosition sunAt(DateTime campus) =>
    SunPosition.at(campusToUtc(campus), 34.24, -118.53);

void main() {
  final map = CampusMap.fromJson(
      jsonDecode(File('assets/campus/campus.json').readAsStringSync())
          as Map<String, dynamic>);
  final afternoon = ShadeGrid(map, sunAt(DateTime(2026, 9, 15, 16)));
  const light = (direct: 600.0, diffuse: 120.0);

  test('campus time follows Los Angeles daylight time', () {
    expect(utcToCampus(DateTime.utc(2026, 7, 1, 19)), DateTime(2026, 7, 1, 12));
    expect(utcToCampus(DateTime.utc(2026, 1, 5, 7)), DateTime(2026, 1, 4, 23));
    // The minutes on each side of both clock changes in 2026.
    expect(utcToCampus(DateTime.utc(2026, 3, 8, 9, 59)).hour, 1);
    expect(utcToCampus(DateTime.utc(2026, 3, 8, 10)).hour, 3);
    expect(utcToCampus(DateTime.utc(2026, 11, 1, 8, 59)).hour, 1);
    expect(utcToCampus(DateTime.utc(2026, 11, 1, 9)).hour, 1);
    expect(utcToCampus(DateTime.utc(2026, 11, 1, 10)).hour, 2);
    for (final t in [DateTime(2026, 7, 1, 12), DateTime(2026, 12, 29, 20, 5)]) {
      expect(utcToCampus(campusToUtc(t)), t);
    }
  });

  test('the sun is where astronomy says it should be', () {
    // At solar noon the height is 90 - latitude + declination.
    double highest(DateTime day) => [
          for (var m = 0; m < 180; m++)
            sunAt(day.add(Duration(hours: 11, minutes: m))).elevation,
        ].reduce((a, b) => a > b ? a : b);
    expect(highest(DateTime(2026, 6, 21)), closeTo(90 - 34.24 + 23.44, 0.1));
    expect(highest(DateTime(2026, 12, 21)), closeTo(90 - 34.24 - 23.44, 0.1));
    expect(sunAt(DateTime(2026, 9, 15, 8)).azimuth, inInclusiveRange(85, 115));
    expect(
        sunAt(DateTime(2026, 9, 15, 17)).azimuth, inInclusiveRange(245, 275));
    expect(sunAt(DateTime(2026, 9, 15, 22)).isUp, isFalse);
  });

  test('shadows fall away from the sun', () {
    // West in the afternoon, so the east side of a tall building is shaded.
    final tower = map.buildings.reduce((a, b) => a.height > b.height ? a : b);
    var east = double.negativeInfinity, south = 0.0, north = 0.0;
    for (var i = 0; i < tower.outline.length; i += 2) {
      if (tower.outline[i] > east) east = tower.outline[i];
      south += tower.outline[i + 1];
    }
    north = south / (tower.outline.length / 2);
    expect(afternoon.isShaded(east + 8, north), isTrue);
    final night = ShadeGrid(map, sunAt(DateTime(2026, 9, 15, 23)));
    expect(night.isShaded(0, 0), isTrue);
  });

  test('longer shadows when the sun is low', () {
    int dark(ShadeGrid g) {
      var n = 0;
      for (var r = 0; r < g.rows; r++) {
        for (var c = 0; c < g.columns; c++) {
          if (g.darkCell(c, r)) n++;
        }
      }
      return n;
    }

    final noon = ShadeGrid(map, sunAt(DateTime(2026, 9, 15, 13)));
    expect(dark(afternoon), greaterThan(dark(noon)));
  });

  test('the shortest route matches the walking table', () {
    final finder = RouteFinder(map, afternoon);
    for (final (a, b) in [
      (CampusBuilding.oviatt, CampusBuilding.sierraCenter),
      (CampusBuilding.jacarandaHall, CampusBuilding.nordhoffHall),
      (CampusBuilding.housingNorth, CampusBuilding.manzanitaHall),
    ]) {
      final route = finder.find(at(a), at(b), RouteChoice.shortest)!;
      expect(route.meters / RouteFinder.metersPerMinute,
          closeTo(walkMinutes(a, b), 0.51),
          reason: '${a.label} to ${b.label}');
    }
  });

  test('each choice is best at what it promises', () {
    final finder = RouteFinder(map, afternoon, sunlight: light);
    for (final a in [CampusBuilding.oviatt, CampusBuilding.redwoodHall]) {
      for (final v in CsunDining.venues) {
        final to = LatLng(v.lat, v.lng);
        final routes = {
          for (final choice in RouteChoice.values)
            choice: finder.find(at(a), to, choice)!,
        };
        for (final MapEntry(:key, value: r) in routes.entries) {
          // It can start and end at other points, which are free of steps.
          if (key == RouteChoice.stepFree) continue;
          const slack = 1e-6;
          expect(routes[RouteChoice.shortest]!.meters,
              lessThanOrEqualTo(r.meters + slack));
          expect(routes[RouteChoice.fastest]!.minutes,
              lessThanOrEqualTo(r.minutes + slack));
          expect(routes[RouteChoice.shade]!.sunDose,
              lessThanOrEqualTo(r.sunDose! + slack));
        }
        expect(routes[RouteChoice.stepFree]!.steps, 0);
      }
    }
  });
}
