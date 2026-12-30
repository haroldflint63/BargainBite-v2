import 'dart:convert';

import 'package:bb_app/v2/data/conditions.dart';
import 'package:bb_app/v2/planner/outdoor_advice.dart';
import 'package:bb_app/v2/services/conditions_service.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:bb_app/v2/services/open_data.dart';
import 'package:bb_app/v2/widgets/data_kind.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sunlight = {
  'hourly': {
    'time': ['2026-12-29T11:00', '2026-12-29T12:00', '2026-12-29T13:00'],
    'shortwave_radiation': [400.0, 510.5, null],
    'direct_radiation': [250, 380, null],
    'diffuse_radiation': [150, 130.5, null],
  },
};
const _alerts = {
  'features': [
    {
      'properties': {
        'event': 'Wind Advisory',
        'severity': 'Moderate',
        'headline': 'Wind Advisory until 6 PM',
        'description': 'North winds 20 to 30 mph.',
        'instruction': null,
        'ends': '2026-12-30T18:00:00-08:00',
        'senderName': 'NWS Los Angeles/Oxnard CA',
      },
    },
  ],
};
const _air = {
  'current': {'us_aqi': 61, 'pm2_5': 10.8, 'aerosol_optical_depth': 0.14},
};
const _dining = {
  'venues': [
    {'name': 'Pueblo', 'open': false, 'menu_url': null},
  ],
};

http.Response _reply(Uri uri) => http.Response(
    jsonEncode(switch (uri.host) {
      'satellite-api.open-meteo.com' => _sunlight,
      'api.weather.gov' => _alerts,
      'air-quality-api.open-meteo.com' => _air,
      _ => _dining,
    }),
    200);

ConditionsService _service(MockClient client,
        {SharedPreferences? prefs, DateTime Function()? clock}) =>
    ConditionsService(OpenData(client: client, prefs: prefs, clock: clock),
        campusApiUrl: 'https://app.test/api/campus');

void main() {
  test('reads every source, and skips hours the satellite has not seen',
      () async {
    final now = await _service(MockClient((r) async => _reply(r.url))).load();
    expect(now.sunlight!.value, hasLength(2));
    expect(now.sunlight!.value.last.total, 510.5);
    expect(now.sunlight!.validAt, DateTime(2026, 12, 29, 12));
    expect(now.alerts!.value.single.event, 'Wind Advisory');
    expect(now.alerts!.value.single.serious, isFalse);
    expect(now.air!.value.label, 'Moderate');
    expect(now.dining!.value['Pueblo']!.open, isFalse);
  });

  test('one broken or changed source does not hide the others', () async {
    final now = await _service(MockClient((r) async => switch (r.url.host) {
          'api.weather.gov' => http.Response('gone', 404),
          'air-quality-api.open-meteo.com' => http.Response('{"a":1}', 200),
          _ => _reply(r.url),
        })).load();
    expect(now.alerts, isNull);
    expect(now.air, isNull);
    expect(now.sunlight, isNotNull);
  });

  test('a saved answer is used when the source fails, and marked cached',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var time = DateTime(2026, 12, 29, 12);
    var online = true;
    var requests = 0;
    final service = _service(MockClient((r) async {
      requests++;
      return online ? _reply(r.url) : http.Response('', 404);
    }), prefs: prefs, clock: () => time);

    await service.load();
    expect(requests, 4);
    time = time.add(const Duration(minutes: 1));
    await service.load();
    expect(requests, 4, reason: 'fresh answers are not asked for again');

    online = false;
    time = time.add(const Duration(minutes: 20));
    final now = await service.load();
    expect(now.sunlight!.kind, DataKind.cached);
    expect(now.sunlight!.fetchedAt, DateTime(2026, 12, 29, 12));

    final before = requests;
    time = time.add(const Duration(seconds: 10));
    await service.load();
    expect(requests, before, reason: 'a failing source is left alone');

    time = time.add(const Duration(hours: 13));
    expect((await service.load()).sunlight, isNull, reason: 'too old');
  });

  group('outdoor advice', () {
    Forecast day({int degrees = 70, int rain = 0, double uv = 2}) => Forecast(
          temperature: degrees,
          code: 0,
          isDay: true,
          hours: [
            HourForecast(
                hour: 12, temperature: degrees, rainChance: rain, uv: uv),
          ],
        );
    OutdoorLevel level(Forecast? f,
            [CampusConditions c = const CampusConditions()]) =>
        OutdoorAdvice.at(12, f, c).level;

    test('follows the published limits', () {
      expect(level(day()), OutdoorLevel.good);
      expect(level(day(degrees: 92)), OutdoorLevel.care);
      expect(level(day(degrees: 104)), OutdoorLevel.avoid);
      expect(level(day(rain: 60)), OutdoorLevel.care);
      expect(level(day(uv: 7)), OutdoorLevel.care);
      expect(level(day(uv: 11)), OutdoorLevel.avoid);
    });

    test('a missing forecast adds no reason', () {
      expect(OutdoorAdvice.at(12, null, const CampusConditions()).reasons,
          isEmpty);
    });

    test('bad air keeps students inside', () {
      CampusConditions air(int index) => CampusConditions(
            air: Reading(AirQuality(index: index, pm25: null, haze: null),
                kind: DataKind.forecast,
                source: 'test',
                fetchedAt: DateTime(2026)),
          );
      expect(level(day(), air(120)), OutdoorLevel.care);
      expect(level(day(), air(160)), OutdoorLevel.avoid);
    });
  });
}
