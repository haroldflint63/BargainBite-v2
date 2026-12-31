import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bb_app/v2/satellite/imaging_passes.dart';
import 'package:bb_app/v2/satellite/orbit.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture =
    jsonDecode(File('test/fixtures/sgp4.json').readAsStringSync()) as List;

void main() {
  test('matches the reference SGP4 code to within a meter for ten days', () {
    for (final entry in _fixture.cast<Map<String, dynamic>>()) {
      final orbit = Orbit.fromJson(entry['elements'])!;
      for (final row in (entry['positions'] as List).cast<List<dynamic>>()) {
        final [minutes, x, y, z] = [for (final v in row) (v as num).toDouble()];
        final p = orbit.after(minutes)!;
        final off = sqrt(pow(p.x - x, 2) + pow(p.y - y, 2) + pow(p.z - z, 2));
        expect(off, lessThan(0.001), reason: '${orbit.name} at $minutes min');
      }
    }
  });

  test('passes are in daylight and within the camera view', () {
    final orbits = {
      for (final (i, entry) in _fixture.indexed)
        ImagingSatellite.all[i]:
            Orbit.fromJson((entry as Map<String, dynamic>)['elements'])!,
    };
    final from = orbits.values.first.epoch;
    final passes = imagingPasses(orbits, from);
    expect(passes, isNotEmpty);
    for (final pass in passes) {
      expect(pass.offsetKm, lessThanOrEqualTo(pass.satellite.widthKm / 2));
      expect(pass.elevation, greaterThan(70));
      // Both programs cross at about 10 to 10:45 AM local solar time.
      expect(pass.time.toUtc().hour, inInclusiveRange(17, 20));
    }
    // The orbits repeat every 10 days (Sentinel-2) and 16 days (Landsat).
    for (final satellite in ImagingSatellite.all.take(3)) {
      expect(passes.where((p) => p.satellite == satellite), isNotEmpty);
    }
  });

  test('a point on the ground is straight up from itself', () {
    const above = GroundPoint(34.24, -118.53, 786);
    expect(above.elevationFrom(campusPoint), closeTo(90, 0.01));
    expect(const GroundPoint(0, 0).kmTo(const GroundPoint(0, 90)),
        closeTo(10007, 1));
  });

  test('bad or high orbits are refused', () {
    final good = (_fixture.first as Map<String, dynamic>)['elements'] as Map;
    expect(Orbit.fromJson(null), isNull);
    expect(Orbit.fromJson({...good, 'EPOCH': 'soon'}), isNull);
    expect(Orbit.fromJson({...good, 'MEAN_MOTION': 1.0027}), isNull);
  });
}
