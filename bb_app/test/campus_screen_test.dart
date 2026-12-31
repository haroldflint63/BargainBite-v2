import 'dart:typed_data';

import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/conditions.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/screens/campus/campus_screen.dart';
import 'package:bb_app/v2/services/conditions_service.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:bb_app/v2/services/open_data.dart';
import 'package:bb_app/v2/services/satellite_images.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:bb_app/v2/data/data_kind.dart';
import 'package:bb_app/v2/widgets/line_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

final _noon = DateTime(2026, 9, 14, 12, 20);

class _Forecast extends ForecastService {
  _Forecast(this.value);
  final Forecast? value;
  @override
  Future<Forecast?> today() async => value;
}

class _Conditions extends ConditionsService {
  _Conditions(this.value)
      : super(
            OpenData(client: MockClient((_) async => http.Response('', 404))));
  final CampusConditions value;
  @override
  Future<CampusConditions> load() async => value;
}

const _forecast = Forecast(
  temperature: 95,
  code: 0,
  isDay: true,
  feelsLike: 96,
  uv: 9,
  hours: [
    HourForecast(
        hour: 12,
        temperature: 95,
        rainChance: 0,
        feelsLike: 96,
        uv: 9,
        sunlight: 800),
    HourForecast(
        hour: 13,
        temperature: 96,
        rainChance: 0,
        feelsLike: 97,
        uv: 9,
        sunlight: 820),
  ],
);

final _conditions = CampusConditions(
  sunlight: Reading([SolarHour(DateTime(2026, 9, 14, 11), 700, 600, 100)],
      kind: DataKind.cached,
      source: 'Test satellite',
      fetchedAt: _noon,
      validAt: DateTime(2026, 9, 14, 11)),
  alerts: Reading([
    WeatherAlert(
        event: 'Heat Advisory',
        severity: 'Moderate',
        headline: 'Heat Advisory until 8 PM',
        description: 'WHAT: hot conditions with temperatures up to 98.',
        instruction: 'Drink plenty of fluids.',
        starts: DateTime(2026, 9, 14, 15),
        ends: DateTime(2026, 9, 14, 20),
        sender: 'NWS Los Angeles'),
    WeatherAlert(
        event: 'Dense Fog Advisory',
        severity: 'Moderate',
        headline: 'Dense Fog Advisory until 9 AM',
        description: '',
        instruction: '',
        starts: null,
        ends: DateTime(2026, 9, 14, 9),
        sender: 'NWS Los Angeles'),
  ], kind: DataKind.cached, source: 'NWS', fetchedAt: _noon),
);

Future<void> _pump(WidgetTester tester, Forecast? forecast,
    CampusConditions conditions, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final state = BBAppState(
      forecast: _Forecast(forecast),
      clock: () => _noon,
      conditions: _Conditions(conditions));
  await state.refreshForecast();
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider(create: (_) => AppNav()),
    ],
    child: MaterialApp(theme: BBTheme.light(), home: const CampusScreen()),
  ));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  for (final size in const [Size(1280, 3200), Size(390, 5000)]) {
    testWidgets('shows readings, sources and alerts at ${size.width}',
        (tester) async {
      await _pump(tester, _forecast, _conditions, size);
      expect(find.text('95°F'), findsOneWidget);
      expect(find.text('Heat Advisory'), findsOneWidget);
      expect(find.text('Mon 9/14, 3 PM to Mon 9/14, 8 PM'), findsOneWidget);
      expect(find.text('Dense Fog Advisory'), findsNothing,
          reason: 'it is over, even if the saved copy still has it');
      expect(find.text('Cached'), findsWidgets);
      expect(find.byType(LineChart), findsOneWidget);

      await tester.tap(find.text('Read the full alert'));
      await tester.pump();
      expect(find.text('Drink plenty of fluids.'), findsOneWidget);
    });
  }

  testWidgets('says so when nothing can be read', (tester) async {
    await _pump(tester, null, const CampusConditions(), const Size(390, 5000));
    expect(find.textContaining('Weather alerts could not be read'),
        findsOneWidget);
    expect(find.textContaining('The forecast is not available'), findsWidgets);
    expect(
        find.textContaining('Sunlight data is not available'), findsOneWidget);
  });

  test('satellite pictures skip the black ones that are not published yet',
      () async {
    final asked = <String>[];
    final images = SatelliteImages(client: MockClient((request) async {
      final time = request.url.queryParameters['TIME']!;
      asked.add(time);
      final published = time.compareTo('2026-09-14T18:00:00Z') <= 0;
      return http.Response.bytes(Uint8List(published ? 60000 : 3171), 200);
    }));
    final latest = await images.latest(DateTime.utc(2026, 9, 14, 19, 20));
    expect(latest!.time, DateTime.utc(2026, 9, 14, 18));
    expect(asked.first, '2026-09-14T18:30:00Z');
    final all = await images.before(latest);
    expect(all, hasLength(9));
    expect(all.first.time, DateTime.utc(2026, 9, 14, 14));
    expect(all.last.time, latest.time);
  });
}
