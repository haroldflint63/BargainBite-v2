import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/planner/budget_planner.dart';
import 'package:flutter_test/flutter_test.dart';

const _anyBudget = 1000000;
final _kitchen = FoodRules(equipment: Equipment.values.toSet());

/// The cases that tools/optimizer/exact.py solves too.
final _cases = <String, BudgetRequest>{
  'dorm, 5 days': const BudgetRequest(budgetCents: _anyBudget),
  'dorm, 7 days, 60 g protein': const BudgetRequest(
      budgetCents: _anyBudget, days: 7, minProteinPerDay: 60),
  'dorm, 3 dinners':
      const BudgetRequest(budgetCents: _anyBudget, days: 3, meals: ['dinner']),
  'dorm, vegan, 5 days': const BudgetRequest(
      budgetCents: _anyBudget, rules: FoodRules(diet: Diet.vegan)),
  'dorm, no nuts or milk, 4 days': const BudgetRequest(
      budgetCents: _anyBudget,
      days: 4,
      rules: FoodRules(
          avoid: {Allergen.peanuts, Allergen.treenuts, Allergen.milk})),
  'full kitchen, 7 days, 80 g protein': BudgetRequest(
      budgetCents: _anyBudget, days: 7, minProteinPerDay: 80, rules: _kitchen),
  'full kitchen, 3 days, no repeats': BudgetRequest(
      budgetCents: _anyBudget, days: 3, maxRepeats: 1, rules: _kitchen),
  'dorm, rice, beans and oats at home': const BudgetRequest(
      budgetCents: _anyBudget,
      pantryFoods: {'rice_pouch', 'black_beans', 'oats'}),
  // The search settings were chosen on the cases above, and not on these.
  'new: dorm, 6 days, lunch and dinner': const BudgetRequest(
      budgetCents: _anyBudget, days: 6, meals: ['lunch', 'dinner']),
  'new: vegetarian, 5 days, 50 g protein': const BudgetRequest(
      budgetCents: _anyBudget,
      minProteinPerDay: 50,
      rules: FoodRules(diet: Diet.vegetarian)),
  'new: full kitchen, 5 days, twice at most':
      BudgetRequest(budgetCents: _anyBudget, maxRepeats: 2, rules: _kitchen),
  'new: full kitchen, no wheat, 7 dinners': BudgetRequest(
      budgetCents: _anyBudget,
      days: 7,
      meals: const ['dinner'],
      rules: FoodRules(
          equipment: Equipment.values.toSet(), avoid: const {Allergen.wheat})),
};

final _exact = File('test/fixtures/budget_exact.json');

void main() {
  if (Platform.environment['WRITE_PROBLEMS'] case final path?) {
    test('write the problems for the exact solver', () {
      File(path).writeAsStringSync(jsonEncode({
        for (final MapEntry(:key, :value) in _cases.entries)
          key: BudgetPlanner(value).toProblem(),
      }));
    });
    return;
  }

  final exact = jsonDecode(_exact.readAsStringSync()) as Map<String, dynamic>;

  for (final MapEntry(key: name, value: request) in _cases.entries) {
    test('$name: keeps every limit, close to the exact lowest bill', () {
      final plan = BudgetPlanner(request).plan() as BudgetPlan;
      expect(plan.dishes, hasLength(request.mealCount));
      final counts = <String, int>{};
      for (final d in plan.dishes) {
        counts[d.recipe.id] = (counts[d.recipe.id] ?? 0) + 1;
        expect(request.rules.conflict(d.recipe), isNull);
        expect(d.recipe.meals, contains(d.meal));
      }
      expect(counts.values.every((n) => n <= request.maxRepeats), isTrue);
      expect(plan.proteinPerDay(request.days),
          greaterThanOrEqualTo(request.minProteinPerDay));
      expect(plan.caloriesPerMeal(),
          greaterThanOrEqualTo(request.minCaloriesPerMeal));
      for (final g in plan.groceries) {
        expect(g.packs * g.food.packGrams,
            greaterThanOrEqualTo(g.gramsUsed - 0.02));
        expect(request.pantryFoods, isNot(contains(g.food.id)));
      }

      final lowest = (exact[name] as Map)['cents'] as int;
      print('$name: ${plan.checkoutCents} against $lowest');
      expect(plan.checkoutCents, greaterThanOrEqualTo(lowest));
      expect(plan.checkoutCents, lessThanOrEqualTo(lowest * 1.03));
    });
  }

  test('an impossible budget says what it would cost, and is not relaxed', () {
    final result = BudgetPlanner(const BudgetRequest(budgetCents: 500)).plan();
    result as NoBudgetPlan;
    expect(result.reason, contains('over your \$5.00'));
    expect(result.cheapest!.checkoutCents, greaterThan(500));
  });

  test('an impossible protein target says the most that was found', () {
    final result = BudgetPlanner(
            const BudgetRequest(budgetCents: _anyBudget, minProteinPerDay: 400))
        .plan();
    expect((result as NoBudgetPlan).reason, contains('400 g'));
  });

  test('too few calories says so, and does not blame protein', () {
    final result = BudgetPlanner(const BudgetRequest(
      budgetCents: _anyBudget,
      days: 1,
      meals: ['breakfast'],
      rules: FoodRules(equipment: {}, avoid: {Allergen.fish, Allergen.peanuts}),
    )).plan();
    expect((result as NoBudgetPlan).reason,
        allOf(contains('350 calories'), isNot(contains('protein'))));
  });

  test('too few recipes says so', () {
    final result = BudgetPlanner(const BudgetRequest(
      budgetCents: _anyBudget,
      days: 7,
      maxRepeats: 1,
      rules:
          FoodRules(equipment: {}, diet: Diet.vegan, avoid: {Allergen.wheat}),
    )).plan();
    expect((result as NoBudgetPlan).reason, contains('equipment, diet'));
  });

  test('a single recipe that fits is a plan', () {
    const request = BudgetRequest(
      budgetCents: _anyBudget,
      days: 2,
      meals: ['lunch'],
      rules: FoodRules(equipment: {}, avoid: {Allergen.fish, Allergen.wheat}),
    );
    final only = SampleRecipes.all
        .where((r) => request.rules.allows(r) && r.meals.contains('lunch'))
        .single;
    final plan = BudgetPlanner(request).plan() as BudgetPlan;
    expect([for (final d in plan.dishes) d.recipe], [only, only]);
  });

  test('the same request gives the same plan', () {
    List<String> ids() => [
          for (final d
              in (BudgetPlanner(_cases.values.first).plan() as BudgetPlan)
                  .dishes)
            d.recipe.id,
        ];
    expect(ids(), ids());
  });
}
