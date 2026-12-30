import 'package:bb_app/v2/agent/agent_tools.dart';
import 'package:bb_app/v2/agent/ask_controller.dart';
import 'package:bb_app/v2/agent/dining_agent.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/screens/ask_screen.dart';
import 'package:bb_app/v2/screens/deals_screen.dart';
import 'package:bb_app/v2/screens/home/today_cards.dart';
import 'package:bb_app/v2/screens/home_screen.dart';
import 'package:bb_app/v2/screens/meal_plan/course_form.dart';
import 'package:bb_app/v2/screens/meal_plan_screen.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:bb_app/v2/shell.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:bb_app/v2/widgets/bb_widgets.dart';
import 'package:bb_app/v2/widgets/deal_card.dart';
import 'package:bb_app/v2/widgets/food_tile.dart';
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
  final state = BBAppState(
    forecast: _NoForecast(),
    clock: () => DateTime(2026, 9, 14, 8), // A Monday.
  );
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider(create: (_) => AppNav()),
      ChangeNotifierProvider(
          create: (_) => AskController(DiningAgent(tools: AgentTools(state)))),
    ],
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
  testWidgets('the rows on Home start with different food', (tester) async {
    await _pump(tester, const HomeScreen(), size: const Size(1280, 6000));
    final firsts = [
      for (final row in tester.widgetList<FoodRow>(find.byType(FoodRow)))
        if (row.tiles.isNotEmpty) row.tiles.first.option.id,
    ];
    expect(firsts.length, greaterThan(5));
    // A short row may have nothing that the others did not show.
    expect(firsts.toSet().length, greaterThanOrEqualTo(firsts.length - 1));
    await _close(tester);
  });

  testWidgets('cards in one row on Home end at the same height',
      (tester) async {
    await _pump(tester, const HomeScreen(), size: const Size(393, 2400));
    final cards = [
      for (final label in [
        'Left to spend this week',
        'Next planned meal',
        'Next class (example)',
        'Weather on campus',
      ])
        tester.getRect(find.ancestor(
            of: find.descendant(
                of: find.byType(TodayCards), matching: find.text(label)),
            matching: find.byType(GlassCard))),
    ];
    for (final [left, right] in [cards.sublist(0, 2), cards.sublist(2)]) {
      expect(left.top, right.top);
      expect(left.bottom, right.bottom);
    }
    await _close(tester);
  });

  testWidgets('Deals search filters, and clearing it restores the list',
      (tester) async {
    await _pump(tester, const DealsScreen());
    await tester.enterText(find.byType(TextField), 'burrito');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1 meal'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('burrito'), findsNothing);
    expect(find.text('8 meals'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('removing a class asks first and can be undone', (tester) async {
    final state = await _pump(tester, const MealPlanScreen());
    final before = state.classes.length;
    final button = find.byTooltip('Remove COMP 110');

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(state.classes, hasLength(before));

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(state.classes, hasLength(before - 1));

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(state.classes, hasLength(before));
    await _close(tester);
  });

  testWidgets('a day opens and closes without moving its title',
      (tester) async {
    await _pump(tester, const MealPlanScreen());
    final friday = find.text('Friday');
    final place = tester.getTopLeft(friday);
    final closed = find.byTooltip('Remove ENGL 115').evaluate().length;

    for (final more in [1, 0]) {
      await tester.tap(friday);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Remove ENGL 115'), findsNWidgets(closed + more));
      expect(tester.getTopLeft(friday), place);
    }
    await _close(tester);
  });

  testWidgets('advice made without AI is not labelled as AI', (tester) async {
    await _pump(tester, const MealPlanScreen());
    await tester.tap(find.text('Coach'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Tips for this week'), findsOneWidget);
    expect(find.textContaining('Written by AI'), findsNothing);
    await _close(tester);
  });

  testWidgets('Ask AI shows offline meals when there is no AI', (tester) async {
    await _pump(tester, const BBV2Shell());
    await tester.tap(find.text('Ask AI'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(AskScreen.suggestions.first.$2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('From the app, not AI.'), findsOneWidget);
    expect(find.textContaining('Campus prices are examples.'), findsOneWidget);
    expect(find.byType(DealCard), findsWidgets);
    await _close(tester);
  });

  testWidgets('a new answer is shown from its start', (tester) async {
    await _pump(tester, const BBV2Shell(), size: const Size(393, 659));
    await tester.tap(find.text('Ask AI'));
    await tester.pump(const Duration(seconds: 1));
    final (_, first) = AskScreen.suggestions.first;
    await tester.tap(find.text(first));
    const second = 'Something with protein';
    for (final question in [first, second]) {
      if (question == second) {
        await tester.enterText(find.byType(EditableText).last, second);
        await tester.testTextInput.receiveAction(TextInputAction.send);
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      final top = tester.getTopLeft(find.byType(SingleChildScrollView)).dy;
      expect(tester.getTopLeft(find.text(question)).dy,
          inInclusiveRange(top, top + 40),
          reason: question);
    }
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
    // Ready to type.
    final field = find.descendant(
        of: find.byType(AskScreen), matching: find.byType(EditableText));
    expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);

    await tester.tap(find.text('Deals'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1)); // Start the animations,
    await tester.pump(const Duration(seconds: 1)); // then let them finish.
    final cards = find.byType(DealCard);
    expect(
        tester.getTopLeft(cards.at(0)).dy, tester.getTopLeft(cards.at(1)).dy);
    await _close(tester);
  });

  testWidgets('a class can meet on several days, and overlaps need consent',
      (tester) async {
    final state = await _pump(tester, const Scaffold(body: CourseForm()));
    await tester.tap(find.text('Save class'));
    await tester.pump();
    expect(find.textContaining('Enter the course number'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'ART 100');
    await tester.tap(find.text('Mon'));
    await tester.tap(find.text('Fri'));
    await tester.tap(find.text('Save class'));
    await tester.pump();
    expect(
        find.textContaining('This overlaps COMP 110 on Mon'), findsOneWidget);
    expect(state.classes.any((b) => b.label == 'ART 100'), isFalse);

    await tester.tap(find.text('Save anyway'));
    await tester.pump();
    final saved = state.classes.where((b) => b.label == 'ART 100').toList();
    expect({for (final b in saved) b.day}, {0, 4});
    expect({for (final b in saved) b.courseId}, hasLength(1));
    await _close(tester);
  });

  testWidgets('editing a class replaces its meetings', (tester) async {
    final state = await _pump(tester, const MealPlanScreen());
    final before = state.classes.length;
    await tester.tap(find.byTooltip('Edit MATH 150').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'MATH 150A');
    await tester.ensureVisible(find.text('Save class'));
    await tester.tap(find.text('Save class'));
    await tester.pumpAndSettle();
    expect(state.classes, hasLength(before));
    expect(state.classes.where((b) => b.label == 'MATH 150'), isEmpty);
    expect(state.classes.where((b) => b.label == 'MATH 150A'), hasLength(2));
    await _close(tester);
  });

  test('walking times are defined for every pair of buildings', () {
    for (final a in CampusBuilding.values) {
      for (final b in CampusBuilding.values) {
        expect(walkMinutes(a, b), a == b ? 0 : greaterThan(0));
      }
    }
  });
}
