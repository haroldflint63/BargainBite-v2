import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/data/student_data.dart';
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
  FoodRules rules = const FoodRules(),
  List<MealPick> picks = const [],
}) =>
    WeekPlanner(
      classes: classes,
      goal: goal,
      preferDorm: preferDorm,
      rules: rules,
      picks: picks,
    ).plan();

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

  test('each day has one breakfast, lunch and dinner, hours apart', () {
    for (final classes in [
      <ClassBlock>[],
      [_class(9, 11), _class(13, 14)],
      [_class(10, 12)],
      [_class(11, 15)],
      [_class(8, 10), _class(12, 18)],
      [_class(17, 20)],
    ]) {
      final meals = _plan(classes).days.first;
      final times = '${meals.map((m) => '${m.mealName} ${m.hour}')}';
      expect(
          [for (final m in meals) m.mealName], ['Breakfast', 'Lunch', 'Dinner'],
          reason: times);
      for (var i = 1; i < meals.length; i++) {
        expect(meals[i].minute - meals[i - 1].minute, greaterThanOrEqualTo(120),
            reason: times);
      }
      for (final meal in meals) {
        expect(meal.minutesToNextClass ?? 60, greaterThanOrEqualTo(60),
            reason: times);
      }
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

  group('a recipe the student chose', () {
    const pick =
        MealPick(day: 0, meal: 'Dinner', recipeId: 'mw_soup_beans_greens');

    test('takes the place of the planner\'s own meal', () {
      final classes = [_class(9, 11), _class(13, 14)];
      final before = _plan(classes, preferDorm: false).days.first;
      final after = _plan(classes, preferDorm: false, picks: [pick]).days.first;
      expect(after.length, before.length);
      final chosen = after.whereType<DormMeal>().single;
      expect(chosen.recipe.id, pick.recipeId);
      expect(chosen.mealName, 'Dinner');
      expect(chosen.picked, isTrue);
    });

    test('is left out and listed when it cannot be made', () {
      for (final plan in [
        // The profile changed.
        _plan([],
            picks: [pick],
            rules: const FoodRules(equipment: {Equipment.kettle})),
        // A class now fills the evening.
        _plan([_class(14, 22)], picks: [pick]),
        // The recipe no longer exists.
        _plan([], picks: [
          const MealPick(day: 0, meal: 'Dinner', recipeId: 'gone'),
        ]),
      ]) {
        expect(plan.dormMeals.where((m) => m.picked), isEmpty);
        expect(plan.unplaced, hasLength(1));
      }
    });

    test('is offered only for meals it suits, with time to cook it', () {
      final slow = SampleRecipes.byId('ov_sheet_tofu_veg')!;
      expect(slow.meals, isNot(contains('breakfast')));
      final rules = FoodRules(equipment: Equipment.values.toSet());
      // Free from 11 to 12 on Monday, and from 20 to 22.
      final classes = [_class(7, 11), _class(12, 20)];
      final slots = WeekPlanner(
        classes: classes,
        goal: MealGoal.balanced,
        preferDorm: true,
        rules: rules,
      ).slotsFor(slow);
      expect([
        for (final s in slots)
          if (s.day == 0) (s.meal, s.minute),
      ], [
        ('Dinner', 20 * 60)
      ]);
      expect(slots.where((s) => s.day == 1), isNotEmpty);
      for (final (:day, :meal, :minute, now: _) in slots) {
        expect(slow.meals, contains(meal.toLowerCase()));
        final plan = _plan(classes, rules: rules, picks: [
          MealPick(day: day, meal: meal, recipeId: slow.id),
        ]);
        expect(plan.unplaced, isEmpty);
        expect(plan.days[day].singleWhere((m) => m.mealName == meal).minute,
            minute);
      }
    });

    test('can be a snack, which is never planned otherwise', () {
      expect(_plan([]).meals.where((m) => m.mealName == 'Snack'), isEmpty);
      const snack = MealPick(day: 2, meal: 'Snack', recipeId: 'apple_pb_stack');
      final plan = _plan([_class(13, 14, day: 2)], picks: [snack]);
      expect([for (final m in plan.days[2]) m.mealName],
          ['Breakfast', 'Lunch', 'Snack', 'Dinner']);
      expect(plan.unplaced, isEmpty);
      expect(_plan([_class(12, 22, day: 2)], picks: [snack]).unplaced, [snack]);
    });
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
