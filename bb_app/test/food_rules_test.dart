// Which recipes fit which kitchen, diet and allergens.
import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/data/recipe_search.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/planner/budget_planner.dart';
import 'package:flutter_test/flutter_test.dart';

const _fridge = Equipment.fridge;
const _microwave = Equipment.microwave;
const _kettle = Equipment.kettle;

const _kitchens = {
  'dorm with a microwave': {_fridge, _microwave},
  'dorm without a microwave': {_fridge, _kettle},
  'dorm without a fridge': {_microwave, _kettle},
  'dorm without appliances': <Equipment>{},
  'dorm with a kettle only': {_kettle},
  'shared kitchen': {
    _fridge, _microwave, _kettle, Equipment.riceCooker, Equipment.airFryer, //
  },
  'full kitchen': {...Equipment.values},
};

Recipe _recipe({
  List<List<Equipment>> needs = const [],
  bool? cold = false,
  EquipmentCategory category = EquipmentCategory.fullKitchen,
  List<Allergen>? allergens = const [],
  bool? vegetarian = true,
}) =>
    Recipe(
      id: 'x',
      name: 'X',
      imageUrl: '',
      items: const [],
      method: const [],
      category: category,
      requiredEquipment: needs,
      needsColdStorage: cold,
      allergens: allergens,
      vegetarian: vegetarian,
    );

String? _conflict(Set<Equipment> kitchen, Recipe recipe) =>
    FoodRules(equipment: kitchen).conflict(recipe);

void main() {
  for (final MapEntry(key: name, value: kitchen) in _kitchens.entries) {
    test('$name: every recipe that fits can be made there', () {
      final rules = FoodRules(equipment: kitchen);
      final fitting = SampleRecipes.all.where(rules.allows).toList();
      expect(fitting, isNotEmpty);
      for (final r in fitting) {
        expect(
            r.requiredEquipment.every((g) => g.any(kitchen.contains)), isTrue,
            reason: r.name);
        if (!kitchen.contains(_fridge)) {
          expect(r.needsColdStorage, isFalse, reason: r.name);
        }
      }
      // The filter on the Recipes page follows the same rule.
      final shown = SampleRecipes.all
          .where((r) => RecipeQuery(canUse: kitchen).allows(r, rules));
      expect(shown, fitting);
    });
  }

  test('a missing tool is named', () {
    final recipe = _recipe(needs: [
      [Equipment.riceCooker],
      [Equipment.blender],
    ]);
    expect(_conflict({_microwave}, recipe), 'Needs rice cooker and blender');
    expect(_conflict({_microwave, Equipment.blender}, recipe),
        'Needs rice cooker');
  });

  test('one tool of a choice is enough', () {
    final recipe = _recipe(needs: [
      [Equipment.oven, Equipment.airFryer],
    ]);
    expect(_conflict({Equipment.airFryer}, recipe), isNull);
    expect(_conflict({Equipment.oven}, recipe), isNull);
    expect(_conflict({_microwave}, recipe), 'Needs oven or air fryer');
  });

  test('food that must stay cold needs a fridge, even if no step does', () {
    final recipe = _recipe(cold: true, needs: [
      [_microwave],
    ]);
    expect(_conflict({_microwave, _fridge}, recipe), isNull);
    expect(_conflict({_microwave}, recipe), contains('stay cold'));
    // Nobody checked this one.
    expect(_conflict({_microwave}, _recipe(cold: null)), contains('cold'));
  });

  test('a plan for a student without a fridge buys nothing that spoils', () {
    final plan = BudgetPlanner(const BudgetRequest(
      budgetCents: 100000,
      days: 3,
      meals: ['lunch', 'dinner'],
      rules: FoodRules(equipment: {_microwave, _kettle}),
    )).plan() as BudgetPlan;
    expect(plan.groceries, isNotEmpty);
    for (final line in plan.groceries) {
      expect(line.food.needsCold, isFalse, reason: line.food.label);
    }
  });

  test('missing facts never count as a match', () {
    const all = {...Equipment.values};
    expect(_conflict(all, _recipe(category: EquipmentCategory.unknown)),
        contains('not verified'));
    expect(
        const FoodRules(equipment: all, avoid: {Allergen.milk})
            .conflict(_recipe(allergens: null)),
        contains('not verified'));
    expect(
        const FoodRules(equipment: all, diet: Diet.vegetarian)
            .conflict(_recipe(vegetarian: null)),
        'Not vegetarian');
    // Protein, cost and time are missing here.
    for (final query in const [
      RecipeQuery(highProtein: true),
      RecipeQuery(maxCost: 100),
      RecipeQuery(maxMinutes: 600),
    ]) {
      expect(query.allows(_recipe(), const FoodRules()), isFalse);
    }
  });

  test('overnight food is not offered as quick', () {
    final overnight =
        SampleRecipes.all.where((r) => (r.passiveMinutes ?? 0) >= 240);
    expect(overnight, isNotEmpty);
    const quick = RecipeQuery(maxMinutes: 15);
    for (final r in overnight) {
      expect(quick.allows(r, const FoodRules()), isFalse, reason: r.name);
      expect(r.totalMinutes, greaterThanOrEqualTo(240));
    }
  });
}
