import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/money.dart';
import 'package:bb_app/v2/data/spending.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/screens/savings_screen.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

/// A Wednesday.
final _now = DateTime(2026, 9, 16, 12);

MealLog _meal(int daysAgo, int cents, {String? place, int? usual}) => MealLog(
      id: '$daysAgo-$cents-$place',
      name: 'Meal',
      cents: cents,
      usualCents: usual,
      place: place,
      at: DateTime(2026, 9, 16 - daysAgo, 9),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('groups spending by day, week and month', () {
    final spending = Spending(
        [_meal(0, 100), _meal(2, 200), _meal(3, 400), _meal(40, 800)], _now);
    int last(SpendingPeriod p) => spending.by(p).last.cents;
    expect(last(SpendingPeriod.day), 100);
    // Monday counts, and the Sunday before it does not.
    expect(last(SpendingPeriod.week), 300);
    expect(last(SpendingPeriod.month), 700);
    expect(spending.by(SpendingPeriod.month)[4].cents, 800);
    expect(spending.by(SpendingPeriod.day), hasLength(14));
    expect(spending.averageMeal(SpendingPeriod.day), 233);
  });

  test('ranks places, and names meals that have none', () {
    final spending = Spending([
      _meal(0, 300, place: "G'mos"),
      _meal(1, 400, place: "G'mos"),
      _meal(1, 500),
    ], _now);
    expect(spending.places(SpendingPeriod.week), [
      (place: "G'mos", cents: 700, meals: 2),
      (place: 'Place not given', cents: 500, meals: 1),
    ]);
  });

  test('estimates next week only from a week or more of history', () {
    ({int cents, int days})? next(List<MealLog> meals) =>
        Spending(meals, _now).nextWeek;
    expect(next([]), isNull);
    expect(next([_meal(6, 700)]), isNull);
    expect(next([_meal(7, 700), _meal(1, 700)]), (cents: 1400, days: 7));
    // Today is not over, so it does not count yet.
    expect(next([_meal(7, 700), _meal(0, 9900)]), (cents: 700, days: 7));
    // Older meals prove the history, but only four weeks are averaged.
    expect(next([_meal(90, 9900), _meal(1, 2800)]), (cents: 700, days: 28));
  });

  test('counts days across a clock change', () {
    // Clocks go back on 1 November 2026.
    final meals = [
      MealLog(id: 'a', name: 'Meal', cents: 700, at: DateTime(2026, 10, 28)),
    ];
    expect(Spending(meals, DateTime(2026, 11, 4, 8)).nextWeek?.days, 7);
  });

  test('reads typed amounts', () {
    expect(parseDollars(' \$4.50 '), 450);
    expect(parseDollars('0'), 0);
    for (final text in ['', 'abc', '-1', '501', '1.2.3']) {
      expect(parseDollars(text), isNull, reason: text);
    }
  });

  test('receipts and places survive saving, and deleting removes them',
      () async {
    final receipt = GroceryReceipt(
        id: 'r', store: 'Ralphs', cents: 1250, at: _now, items: const ['Eggs']);
    expect(
        GroceryReceipt.fromJson(receipt.toJson())!.toJson(), receipt.toJson());
    expect(GroceryReceipt.fromJson({'id': 'r'}), isNull);
    expect(MealLog.fromJson(_meal(1, 5, place: 'Subway').toJson())!.place,
        'Subway');

    final state = BBAppState()..addReceipt(receipt);
    expect(state.toJson()['receipts'], hasLength(1));
    await state.deleteEverything();
    expect(state.receipts, isEmpty);
  });

  for (final width in [390.0, 1200.0]) {
    testWidgets('shows spending by period and place, $width wide',
        (tester) async {
      tester.view
        ..physicalSize = Size(width, 3600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = BBAppState(clock: () => _now)
        ..logMeal(_meal(0, 650, place: 'Subway', usual: 900))
        ..logMeal(_meal(9, 350))
        ..addReceipt(
            GroceryReceipt(id: 'r', store: 'Ralphs', cents: 1250, at: _now));
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(theme: BBTheme.light(), home: const SavingsScreen()),
      ));
      expect(find.text('Saved so far'), findsOneWidget);
      expect(find.text(r'$2.50'), findsOneWidget);
      expect(find.text('Spending by week'), findsOneWidget);
      // Groceries never count as a meal.
      expect(find.text('Grocery receipts'), findsOneWidget);
      expect(find.text(r'$10.00'), findsOneWidget);

      await tester.tap(find.text('Months'));
      await tester.pump();
      expect(find.text('Spending by month'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete Ralphs'));
      await tester.pump();
      expect(state.receipts, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Undo'));
      expect(state.receipts, hasLength(1));
    });
  }
}
