import 'package:bb_app/v2/data/csun_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CsunDining', () {
    test('every venue has on-campus coordinates near CSUN', () {
      // Tight bbox around CSUN main campus.
      const minLat = 34.235, maxLat = 34.251;
      const minLng = -118.534, maxLng = -118.523;
      for (final v in CsunDining.venues) {
        expect(v.lat, inInclusiveRange(minLat, maxLat),
            reason: '${v.name} latitude off campus');
        expect(v.lng, inInclusiveRange(minLng, maxLng),
            reason: '${v.name} longitude off campus');
      }
    });

    test('openAt filters by hour correctly', () {
      final morning = CsunDining.openAt(8);
      expect(morning.any((v) => v.id == 'freudian-usu'), isTrue);
      expect(morning.any((v) => v.id == 'bamboo-terrace'), isFalse,
          reason: "Bamboo Terrace opens at 11");
    });

    test('byId returns the requested venue', () {
      expect(CsunDining.byId('panda').name, 'Panda Express');
    });
  });

  group('walkMinutes', () {
    test('symmetric and zero on self', () {
      expect(walkMinutes(CampusBuilding.usu, CampusBuilding.usu), 0);
      expect(
        walkMinutes(CampusBuilding.usu, CampusBuilding.oviatt),
        walkMinutes(CampusBuilding.oviatt, CampusBuilding.usu),
      );
    });

    test('returns positive default for unmapped pair', () {
      final m =
          walkMinutes(CampusBuilding.citrusHall, CampusBuilding.liveOakHall);
      expect(m, greaterThan(0));
    });
  });

  test('distances are in feet and miles', () {
    expect([
      for (final m in [90.0, 160.0, 450.0, 1609.344]) formatDistance(m)
    ], [
      '300 ft',
      '500 ft',
      '0.3 mi',
      '1.0 mi'
    ]);
  });
}
