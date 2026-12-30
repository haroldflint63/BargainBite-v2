import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/planner/week_planner.dart';
import 'package:flutter_test/flutter_test.dart';

ClassBlock _class(int start, int end, {int day = 0}) => ClassBlock(
      id: '$day-$start',
      label: 'COMP $start',
      day: day,
      startHour: start,
      endHour: end,
      location: CampusBuilding.jacarandaHall,
    );

WeekPlan _plan(
  List<ClassBlock> classes, {
  MealGoal goal = MealGoal.balanced,
  bool preferDorm = true,
}) =>
    WeekPlanner(classes: classes, goal: goal, preferDorm: preferDorm).plan();

void main() {
  test('meals never overlap a class', () {
    final classes = [_class(9, 11), _class(13, 14), _class(17, 20)];
    final meals = _plan(classes).days.first;
    expect(meals, isNotEmpty);
    for (final meal in meals) {
      expect(
        classes.any((c) => meal.hour >= c.startHour && meal.hour < c.endHour),
        isFalse,
        reason: '${meal.mealName} at ${meal.hour}:00',
      );
    }
  });

  test('a day full of classes has no meals', () {
    expect(_plan([_class(7, 22)]).days.first, isEmpty);
  });

  test('overlapping classes are treated as one busy block', () {
    final hours =
        _plan([_class(8, 14), _class(9, 10)]).days.first.map((m) => m.hour);
    expect(hours.where((h) => h >= 8 && h < 14), isEmpty);
  });

  test('a short gap between classes gets a campus meal', () {
    final meals = _plan([_class(9, 11), _class(12, 14)]).days.first;
    final lunch = meals.singleWhere((m) => m.hour == 11);
    expect(lunch, isA<CampusMeal>());
    expect(lunch.nextClass?.startHour, 12);
    expect(lunch.minutesToNextClass, 60);
  });

  test('turning dorm cooking off plans only campus meals', () {
    final plan = _plan([_class(9, 11)], preferDorm: false);
    expect(plan.dormMeals, isEmpty);
    expect(plan.campusMeals, isNotEmpty);
  });

  test('campus venues are open when the meal is planned', () {
    for (final meal in _plan([], preferDorm: false).campusMeals) {
      expect(meal.venue.isOpenAt(meal.hour), isTrue, reason: meal.title);
    }
  });

  test('the goal changes which recipes are picked', () {
    final cheap = _plan([], goal: MealGoal.cheapest);
    final protein = _plan([], goal: MealGoal.highProtein);
    int grams(WeekPlan p) =>
        p.dormMeals.fold(0, (sum, m) => sum + m.recipe.proteinGrams!);
    expect(cheap.totalCost, lessThan(protein.totalCost));
    expect(grams(protein), greaterThan(grams(cheap)));
  });

  test('totals and venue visits add up', () {
    final plan = _plan([_class(9, 11), _class(12, 14)]);
    expect(
        plan.cashCost + plan.diningDollarCost, closeTo(plan.totalCost, 0.001));
    expect(plan.venueVisits.fold<int>(0, (n, e) => n + e.value),
        plan.campusMeals.length);
    expect(plan.toText(), startsWith('Mon\n'));
    expect('cook '.allMatches(plan.toText()), hasLength(plan.dormMeals.length));
    expect('eat at '.allMatches(plan.toText()),
        hasLength(plan.campusMeals.length));
  });

  test('dining pacing says whether the balance covers the week', () {
    final plan = _plan([_class(9, 11), _class(12, 14)], preferDorm: false);
    final cost = plan.diningDollarCost;
    expect(cost, greaterThan(0));
    expect(plan.diningPacing(cost + 5), endsWith('leaves \$5.00.'));
    expect(plan.diningPacing(cost), endsWith('leaves \$0.00.'));
    expect(plan.diningPacing(cost - 5), endsWith('\$5.00 more than you have.'));
  });
}
