import 'dart:math';

import '../data/recipe.dart';
import '../data/recipe_catalog.g.dart';
import '../data/recipes.dart';
import '../data/student_data.dart';

/// What a grocery plan must meet. None of these is ever relaxed quietly.
class BudgetRequest {
  const BudgetRequest({
    required this.budgetCents,
    this.days = 5,
    this.meals = const ['breakfast', 'lunch', 'dinner'],
    this.minProteinPerDay = 0,
    this.minCaloriesPerMeal = 350,
    this.maxRepeats = 3,
    this.rules = const FoodRules(),
    this.pantryFoods = const {},
  });

  final int budgetCents;
  final int days;
  final List<String> meals;
  final int minProteinPerDay;

  /// An average. It stops the cheapest plan from being a handful of crackers.
  final int minCaloriesPerMeal;

  /// How often one recipe may appear.
  final int maxRepeats;
  final FoodRules rules;

  /// Ids of foods the student has. The app does not know how much, so it
  /// counts them as enough.
  final Set<String> pantryFoods;

  int get mealCount => days * meals.length;
}

class PlannedDish {
  const PlannedDish(this.day, this.meal, this.recipe);

  /// 0 is the first day.
  final int day;
  final String meal;
  final Recipe recipe;
}

class GroceryLine {
  const GroceryLine(this.food, this.gramsUsed, this.packs);

  final Food food;
  final double gramsUsed;
  final int packs;

  int get cents => packs * food.packCents;

  /// Such as "oats" or "eggs, 2 packages".
  String get label =>
      packs == 1 ? food.label : '${food.label}, $packs packages';
}

sealed class BudgetResult {
  const BudgetResult();
}

class BudgetPlan extends BudgetResult {
  const BudgetPlan(this.dishes, this.groceries);

  final List<PlannedDish> dishes;

  /// What to buy. Whole packages, because that is how stores sell food.
  final List<GroceryLine> groceries;

  int get checkoutCents => groceries.fold(0, (sum, g) => sum + g.cents);

  /// The value of the food in the meals. Lower than [checkoutCents], because
  /// packages have leftovers.
  int get usedCents => groceries
      .fold(0.0,
          (sum, g) => sum + g.gramsUsed / g.food.packGrams * g.food.packCents)
      .round();

  double proteinPerDay(int days) =>
      dishes.fold(0, (sum, d) => sum + d.recipe.proteinGrams!) / days;
  double caloriesPerMeal() =>
      dishes.fold(0, (sum, d) => sum + d.recipe.calories!) / dishes.length;
}

/// No plan meets every limit. [reason] says which one and what would work.
class NoBudgetPlan extends BudgetResult {
  const NoBudgetPlan(this.reason, {this.cheapest});

  final String reason;

  /// The cheapest plan found that meets everything except the budget.
  final BudgetPlan? cheapest;
}

/// Picks recipes so that the bill at the store is as low as possible.
///
/// Buying whole packages means one recipe's price depends on the others, so
/// this is a combinatorial problem. It uses simulated annealing, which runs in
/// the browser. `test/budget_planner_test.dart` compares its bills with exact
/// ones from OR-Tools.
class BudgetPlanner {
  BudgetPlanner(this.request, {this.seed = 1}) {
    for (final r in SampleRecipes.all) {
      if (r.proteinGrams != null &&
          r.calories != null &&
          request.rules.allows(r) &&
          r.meals.any(request.meals.contains)) {
        _recipes.add(r);
      }
    }
    final index = <String, int>{};
    for (final r in _recipes) {
      final grams = <int, double>{};
      for (final i in r.items) {
        final food = catalogFoods[i.foodId];
        if (food == null ||
            i.optional ||
            i.grams == null ||
            food.packCents == 0 ||
            request.pantryFoods.contains(food.id)) {
          continue;
        }
        final f = index.putIfAbsent(food.id, () {
          _foods.add(food);
          return _foods.length - 1;
        });
        grams[f] = (grams[f] ?? 0) + i.grams!;
      }
      _uses.add(
          [for (final MapEntry(:key, :value) in grams.entries) (key, value)]);
    }
    _slots = [
      for (final meal in request.meals)
        for (var d = 0; d < request.days; d++) meal,
    ];
  }

  final BudgetRequest request;
  final int seed;

  static const _restarts = 12;
  static const _movesPerRestart = 15000;

  /// Cents of penalty for each missing gram or calorie while searching. High
  /// enough that breaking a limit never pays.
  static const _proteinPenalty = 40.0;
  static const _caloriePenalty = 2.0;

  final _recipes = <Recipe>[];
  final _foods = <Food>[];

  /// Grams of each food in one batch, by recipe.
  final _uses = <List<(int, double)>>[];
  late final List<String> _slots;

  late final _counts = List.filled(_recipes.length, 0);
  late final _grams = List.filled(_foods.length, 0.0);
  int _cents = 0, _protein = 0, _calories = 0;

  int get _proteinNeeded => request.minProteinPerDay * request.days;
  int get _caloriesNeeded => request.minCaloriesPerMeal * request.mealCount;

  static int _packs(double grams, Food f) =>
      grams < 0.01 ? 0 : ((grams - 0.01) / f.packGrams).ceil();

  /// One batch makes several servings, so the third bowl of a four-bowl
  /// recipe costs nothing more.
  void _change(int recipe, int by) {
    final r = _recipes[recipe];
    final before = (_counts[recipe] / r.servings!).ceil();
    _counts[recipe] += by;
    final batches = (_counts[recipe] / r.servings!).ceil() - before;
    _protein += by * r.proteinGrams!;
    _calories += by * r.calories!;
    if (batches == 0) return;
    for (final (f, grams) in _uses[recipe]) {
      final food = _foods[f];
      _cents -= _packs(_grams[f], food) * food.packCents;
      _grams[f] += grams * batches;
      _cents += _packs(_grams[f], food) * food.packCents;
    }
  }

  void _changeAll(List<int> recipes, int by) {
    for (final r in recipes) {
      _change(r, by);
    }
  }

  bool get _meetsNutrition =>
      _protein >= _proteinNeeded && _calories >= _caloriesNeeded;

  double get _score =>
      _cents +
      _proteinPenalty * max(0, _proteinNeeded - _protein) +
      _caloriePenalty * max(0, _caloriesNeeded - _calories);

  BudgetResult plan() {
    final choices = {
      for (final meal in request.meals)
        meal: [
          for (final (i, r) in _recipes.indexed)
            if (r.meals.contains(meal)) i,
        ],
    };
    for (final MapEntry(key: meal, value: options) in choices.entries) {
      if (options.length * request.maxRepeats < request.days) {
        return NoBudgetPlan(options.isEmpty
            ? 'No $meal recipe fits your equipment, diet and allergens.'
            : 'Only ${options.length} $meal '
                '${options.length == 1 ? 'recipe fits' : 'recipes fit'} your '
                'equipment, diet and allergens. Allow more repeats or plan '
                'fewer days.');
      }
    }

    final random = Random(seed);
    List<int>? best;
    var bestCents = 1 << 30;
    var mostProtein = 0;
    void compare(List<int> picks) {
      mostProtein = max(mostProtein, _protein);
      if (_meetsNutrition && _cents < bestCents) {
        bestCents = _cents;
        best = [...picks];
      }
    }

    for (var restart = 0; restart < _restarts; restart++) {
      final picks = _start(choices, random);
      if (picks == null) break;
      // With one recipe to choose from, no move changes this plan.
      compare(picks);
      var score = _score;
      for (var move = 0; move < _movesPerRestart; move++) {
        final heat = 400 * pow(0.004, move / _movesPerRestart);
        final slot = random.nextInt(_slots.length);
        final options = choices[_slots[slot]]!;
        // Often try a dish that is already in the plan, because a second
        // helping from the same batch or package costs little.
        final repeat = picks[random.nextInt(picks.length)];
        final next = random.nextInt(3) == 0 && options.contains(repeat)
            ? repeat
            : options[random.nextInt(options.length)];
        final old = picks[slot];
        if (next == old) continue;
        // Sometimes replace every helping of the old dish. Dropping only one
        // saves nothing while the rest of its package is still needed.
        final everywhere = random.nextInt(3) == 0;
        final changes = [
          for (var s = 0; s < picks.length; s++)
            if (s == slot ||
                everywhere &&
                    picks[s] == old &&
                    _recipes[next].meals.contains(_slots[s]))
              s,
        ];
        if (_counts[next] + changes.length > request.maxRepeats) continue;
        _change(old, -changes.length);
        _change(next, changes.length);
        final changed = _score;
        if (changed <= score ||
            random.nextDouble() < exp((score - changed) / heat)) {
          for (final s in changes) {
            picks[s] = next;
          }
          score = changed;
          compare(picks);
        } else {
          _change(next, -changes.length);
          _change(old, changes.length);
        }
      }
      _changeAll(picks, -1);
    }
    final found = best;
    if (found == null) {
      return NoBudgetPlan(mostProtein < _proteinNeeded
          ? 'No plan with these recipes reaches ${request.minProteinPerDay} g '
              'of protein a day. The most found was '
              '${mostProtein ~/ request.days} g. Lower the target or allow '
              'more repeats.'
          : 'The recipes that fit your equipment, diet and allergens are too '
              'light. A plan needs ${request.minCaloriesPerMeal} calories a '
              'meal on average. Add another meal'
              '${request.minProteinPerDay > 0 ? ', lower the protein target' : ''}'
              ' or allow more repeats.');
    }
    final plan = _build(found);
    return plan.checkoutCents <= request.budgetCents
        ? plan
        : NoBudgetPlan(
            'The cheapest plan found costs '
            '\$${(plan.checkoutCents / 100).toStringAsFixed(2)} at the store, '
            'which is over your \$${(request.budgetCents / 100).toStringAsFixed(2)}'
            '. Raise the budget, plan fewer days'
            '${request.minProteinPerDay > 0 ? ', lower the protein target' : ''}'
            ' or add what you have to your pantry.',
            cheapest: plan,
          );
  }

  /// A random plan that respects the repeat limit.
  List<int>? _start(Map<String, List<int>> choices, Random random) {
    // Meals with the fewest recipes choose first.
    final order = List.generate(_slots.length, (i) => i)
      ..sort((a, b) =>
          choices[_slots[a]]!.length.compareTo(choices[_slots[b]]!.length));
    final picks = List.filled(_slots.length, -1);
    for (final slot in order) {
      final open = [
        for (final r in choices[_slots[slot]]!)
          if (_counts[r] < request.maxRepeats) r,
      ];
      if (open.isEmpty) {
        for (final r in picks.where((r) => r >= 0)) {
          _change(r, -1);
        }
        return null;
      }
      picks[slot] = open[random.nextInt(open.length)];
      _change(picks[slot], 1);
    }
    return picks;
  }

  BudgetPlan _build(List<int> picks) {
    _changeAll(picks, 1);
    final groceries = [
      for (final (f, food) in _foods.indexed)
        if (_grams[f] > 0.01)
          GroceryLine(food, _grams[f], _packs(_grams[f], food)),
    ]..sort((a, b) => b.cents.compareTo(a.cents));
    _changeAll(picks, -1);

    // Spread repeats out, so the same dish is not on one day twice if it can
    // be helped.
    final dishes = <PlannedDish>[];
    final onDay = List.generate(request.days, (_) => <int>{});
    for (final (m, meal) in request.meals.indexed) {
      final left = picks.sublist(m * request.days, (m + 1) * request.days)
        ..sort();
      for (var d = 0; d < request.days; d++) {
        final fresh = left.indexWhere((r) => !onDay[d].contains(r));
        final pick = left.removeAt(max(0, fresh));
        onDay[d].add(pick);
        dishes.add(PlannedDish(d, meal, _recipes[pick]));
        // Send the rest of a repeated dish to the back of the line.
        final same = left.where((r) => r == pick).toList();
        left
          ..removeWhere((r) => r == pick)
          ..addAll(same);
      }
    }
    dishes.sort((a, b) => a.day != b.day
        ? a.day - b.day
        : request.meals.indexOf(a.meal) - request.meals.indexOf(b.meal));
    return BudgetPlan(dishes, groceries);
  }

  /// The same problem as plain data, for the exact solver.
  Map<String, Object> toProblem() => {
        'days': request.days,
        'meals': request.meals,
        'protein': _proteinNeeded,
        'calories': _caloriesNeeded,
        'repeats': request.maxRepeats,
        'foods': [
          for (final f in _foods) [f.packGrams, f.packCents],
        ],
        'recipes': [
          for (final (i, r) in _recipes.indexed)
            {
              'meals': r.meals,
              'servings': r.servings,
              'protein': r.proteinGrams,
              'calories': r.calories,
              'uses': [
                for (final (f, grams) in _uses[i]) [f, grams],
              ],
            },
        ],
      };
}
