import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/screens/ask_screen.dart';
import 'package:bb_app/v2/screens/deals_screen.dart';
import 'package:bb_app/v2/screens/meal_plan/add_class_sheet.dart';
import 'package:bb_app/v2/screens/meal_plan_screen.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:bb_app/v2/shell.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:bb_app/v2/widgets/deal_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _NoForecast extends ForecastService {
  @override
  Future<Forecast?> today() async => null;
}

Future<BBAppState> _pump(WidgetTester tester, Widget screen,
    {Size size = const Size(430, 2400)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final state = BBAppState(forecast: _NoForecast());
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: state,
    child: MaterialApp(theme: BBTheme.light(), home: screen),
  ));
  await tester.pump(const Duration(seconds: 2));
  return state;
}

/// Removes the screen and lets image-cache and animation timers finish.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 30));
}

void main() {
  testWidgets('Deals search filters, and clearing it restores the list',
      (tester) async {
    await _pump(tester, const DealsScreen());
    await tester.enterText(find.byType(TextField), 'burrito');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1 pick across CSUN dining'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('burrito'), findsNothing);
    expect(find.text('8 picks across CSUN dining'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Planner removes a class, and labels canned advice honestly',
      (tester) async {
    final state = await _pump(tester, const MealPlanScreen());
    final before = state.classes.length;
    await tester.tap(find.byTooltip('Remove class').first);
    await tester.pump(const Duration(seconds: 1));
    expect(state.classes.length, before - 1);

    await tester.tap(find.text('Coach'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('COACH'), findsOneWidget);
    expect(find.text('AI COACH'), findsNothing);
    await _close(tester);
  });

  testWidgets('Ask AI shows offline meals when there is no AI', (tester) async {
    await _pump(tester, const BBV2Shell());
    await tester.tap(find.text('Ask AI'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(AskScreen.suggestions.first.$2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(
        find.text('From the app, not AI · sample campus data'), findsOneWidget);
    expect(find.byType(DealCard), findsWidgets);
    await _close(tester);
  });

  testWidgets('wide screens get a side rail, columns and Ctrl+K',
      (tester) async {
    await _pump(tester, const BBV2Shell(), size: const Size(1440, 900));
    expect(find.textContaining('Ctrl+K'), findsOneWidget);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Ask BargainByte'), findsOneWidget);

    await tester.tap(find.text('Deals'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1)); // Start the animations,
    await tester.pump(const Duration(seconds: 1)); // then let them finish.
    final cards = find.byType(DealCard);
    expect(
        tester.getTopLeft(cards.at(0)).dy, tester.getTopLeft(cards.at(1)).dy);
    await _close(tester);
  });

  testWidgets('Add class explains what is missing', (tester) async {
    await _pump(tester, const Scaffold(body: AddClassSheet()));
    await tester.tap(find.text('Add to week'));
    await tester.pump();
    expect(find.text('Enter a class name.'), findsOneWidget);
  });

  test('walking times are defined for every pair of buildings', () {
    for (final a in CampusBuilding.values) {
      for (final b in CampusBuilding.values) {
        expect(walkMinutes(a, b), a == b ? 0 : greaterThan(0));
      }
    }
  });
}
