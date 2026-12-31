import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_page.dart';

const _forecast =
    Forecast(temperature: 70, code: 0, isDay: true, hours: <HourForecast>[]);

class _CountingForecast extends ForecastService {
  int reads = 0;

  @override
  Future<Forecast?> today() async {
    reads++;
    return _forecast;
  }
}

/// What happens to a page that stays open for hours.
void main() {
  test("yesterday's forecast is not shown as today's", () async {
    var time = DateTime(2026, 9, 14, 23, 50);
    final state =
        BBAppState(forecast: FixedForecast(_forecast), clock: () => time);
    await state.refreshForecast();
    expect(state.forecast, isNotNull);
    time = DateTime(2026, 9, 15, 0, 5);
    expect(state.forecast, isNull);
  });

  testWidgets('reads the weather again, but not in a hidden tab',
      (tester) async {
    final opened = tester.binding.clock.now();
    final forecasts = _CountingForecast();
    var updates = 0;
    final state = BBAppState(
      forecast: forecasts,
      clock: () => DateTime(2026, 9, 14, 8)
          .add(tester.binding.clock.now().difference(opened)),
    )..addListener(() => updates++);
    await TestPage(state: state).pumpApp(tester);
    expect(forecasts.reads, 1);

    updates = 0;
    await tester.pump(const Duration(minutes: 1));
    expect(updates, 1, reason: 'the time moved on');
    expect(forecasts.reads, 1, reason: 'the weather is fresh');

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(minutes: 1));
    }
    expect(forecasts.reads, 2);

    void life(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    life(AppLifecycleState.inactive);
    life(AppLifecycleState.hidden);
    updates = 0;
    await tester.pump(const Duration(hours: 1));
    expect((forecasts.reads, updates), (2, 0));

    life(AppLifecycleState.inactive);
    life(AppLifecycleState.resumed);
    await tester.pump();
    expect(forecasts.reads, 3);
    await TestPage.close(tester);
  });
}
