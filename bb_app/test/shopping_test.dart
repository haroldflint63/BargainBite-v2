import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/recipe_catalog.g.dart';
import 'package:bb_app/v2/data/recipe_search.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/data/shopping.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a recipe adds what is missing, in whole packages', () {
    final recipe = SampleRecipes.byId('mw_soup_beans_greens')!;
    final first = recipe.items.firstWhere((i) => !i.optional).foodId!;
    final state = BBAppState()
      ..addPantryItems([
        PantryItem(name: catalogFoods[first]!.label, foodId: first),
      ]);
    final missing = PantryMatch(recipe, state.pantry).missing;
    expect(missing, isNotEmpty);

    state.addToShopping(shoppingFor(missing));
    expect(state.shopping, hasLength(missing.length));
    expect(state.shopping.any((s) => s.foodId == first), isFalse);
    for (final item in state.shopping) {
      expect(item.packs, greaterThanOrEqualTo(1));
      expect(
          item.packs * item.food!.packGrams, greaterThanOrEqualTo(item.grams));
      expect(item.cents, item.packs * item.food!.packCents);
    }
  });

  test('more of the same food raises its amount instead of repeating it', () {
    final oats = catalogFoods['oats']!;
    final state = BBAppState();
    ShoppingItem item(double grams) =>
        ShoppingItem(name: oats.label, foodId: oats.id, grams: grams);
    state
      ..addToShopping([item(oats.packGrams * 0.6)])
      ..addToShopping([item(oats.packGrams * 0.6)]);
    expect(state.shopping.single.packs, 2);
    expect(state.shopping.single.label, '${oats.label}, 2 packages');

    // What was already bought is not added to.
    state
      ..setBought(state.shopping.single, true)
      ..addToShopping([item(40)]);
    expect(state.shopping, hasLength(2));
  });

  test('bought food moves to the pantry', () {
    final state = BBAppState()
      ..addToShopping(const [
        ShoppingItem(name: 'oats', foodId: 'oats', grams: 40),
        ShoppingItem(name: 'Birthday candles'),
      ]);
    expect(state.shopping.last.cents, isNull);
    state
      ..setBought(state.shopping.first, true)
      ..putAwayShopping();
    expect(state.shopping.single.name, 'Birthday candles');
    expect(state.pantryFoods, {'oats'});
  });

  test('the list and the chosen meals survive a round trip', () {
    const item =
        ShoppingItem(name: 'oats', foodId: 'oats', grams: 40, bought: true);
    final back = ShoppingItem.fromJson(item.toJson())!;
    expect((back.name, back.foodId, back.grams, back.bought),
        ('oats', 'oats', 40, true));
    const pick = MealPick(day: 6, meal: 'Snack', recipeId: 'pb_oat_bites');
    final same = MealPick.fromJson(pick.toJson())!;
    expect((same.day, same.meal, same.recipeId), (6, 'Snack', 'pb_oat_bites'));
    for (final broken in [
      null,
      'text',
      <String, dynamic>{},
      {'day': 9, 'meal': 'Lunch', 'recipe': 'x'},
    ]) {
      expect(ShoppingItem.fromJson(broken), isNull);
      expect(MealPick.fromJson(broken), isNull);
    }
  });

  test('a second recipe for the same meal replaces the first', () {
    final state = BBAppState()
      ..pickMeal(const MealPick(day: 1, meal: 'Dinner', recipeId: 'a'))
      ..pickMeal(const MealPick(day: 1, meal: 'Dinner', recipeId: 'b'));
    expect(state.picks.single.recipeId, 'b');
    state.removePick(1, 'Dinner');
    expect(state.picks, isEmpty);
  });
}
