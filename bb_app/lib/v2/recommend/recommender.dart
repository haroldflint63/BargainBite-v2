import 'package:collection/collection.dart';

import '../data/bb_state.dart';
import '../data/recipes.dart';
import '../data/student_data.dart';
import '../data/usage.dart';
import 'features.dart';
import 'food_option.dart';
import 'ranking_weights.g.dart';

/// One suggestion, and how each feature moved it up or down.
class Recommendation {
  const Recommendation(this.option, this.differences, this.parts);

  final FoodOption option;

  /// How far each feature is from the average of the options on offer now.
  final Map<String, double> differences;

  /// Weight times difference. For a linear model these are its exact SHAP
  /// values. They add up to [score]. Something that every option shares, such
  /// as calm weather, comes out as zero, so it is never given as a reason.
  final Map<String, double> parts;

  double get score => parts.values.fold(0, (sum, v) => sum + v);

  /// The parts that matter, strongest first, in words.
  List<({String text, bool helps})> reasons({int limit = 4}) {
    final strongest = parts.entries.where((e) => e.value.abs() > 0.08).toList()
      ..sort((a, b) => b.value.abs().compareTo(a.value.abs()));
    return [
      for (final MapEntry(:key, :value) in strongest.take(limit))
        (
          text: value > 0 ? _reasons[key]!.$1 : _reasons[key]!.$2,
          helps: value > 0,
        ),
    ];
  }

  static const _reasons = {
    'price': ('Costs little for your meal budget', 'Takes more of your budget'),
    'protein': ('Has plenty of protein', 'Has little protein'),
    'energy': ('Filling', 'A small portion'),
    'time': ('Leaves you time to spare', 'Uses much of your free time'),
    'walk': ('Little or no walk', 'A longer walk'),
    'bad_weather_walk': (
      'Keeps you out of the weather',
      'A walk in uncomfortable weather'
    ),
    'warm_meal_when_cold': ('Warm food for a cold day', 'Not served warm'),
    'cold_meal_when_hot': ('Cool food for a hot day', 'Not a cool dish'),
    'saved': ('You saved it', 'Not one of your saved recipes'),
    'eaten_lately': ('You have not had it lately', 'You had it recently'),
    'cooked': ('You can make it yourself', 'You have to go out for it'),
    'protein_goal': ('Fits your high-protein goal', 'Low for a protein goal'),
    'price_goal': ('Fits your goal to spend less', 'Pricey for your goal'),
  };
}

/// Why an option was left out before ranking.
enum Exclusion { diet, time, budget, closed, meal }

class Recommendations {
  const Recommendations(this.items, this.excluded, {this.minutesFree});

  final List<Recommendation> items;

  /// How many options each limit removed.
  final Map<Exclusion, int> excluded;

  /// Minutes until the next class today, or null when there is none.
  final int? minutesFree;
}

/// Suggests food in two steps. Limits come first and are never scored away:
/// diet, allergens, equipment, budget, opening hours and time. A linear model
/// then ranks what is left.
class Recommender {
  const Recommender(this.state);

  final BBAppState state;

  /// The longest gap that still counts as short on time.
  static const _maxMinutesFree = 180;

  static String mealAt(int hour) => switch (hour) {
        < 11 => 'breakfast',
        < 15 => 'lunch',
        < 17 => 'snack',
        _ => 'dinner',
      };

  int? get _minutesToClass {
    final next = state.nextClass;
    final now = state.now();
    if (next == null || next.start.day != now.day) return null;
    final minutes = next.start.difference(now).inMinutes;
    return minutes < 24 * 60 ? minutes : null;
  }

  Situation get situation {
    final now = state.now();
    final hour = state.forecast?.at(now.hour);
    final feels = (hour?.feelsLike ?? hour?.temperature ?? 68).toDouble();
    final mealsLeft = (8 - now.weekday) * 3;
    return Situation(
      mealBudget: (state.budgetLeft / mealsLeft).clamp(1.0, 50.0),
      minutesFree:
          (_minutesToClass ?? _maxMinutesFree).clamp(0, _maxMinutesFree),
      goal: state.goal,
      feelsLike: feels,
      badWeather: Situation.badWeatherFrom(
          feelsLike: feels, raining: (hour?.rainChance ?? 0) >= 50),
    );
  }

  Exclusion? _excluded(FoodOption o, Situation s, bool ignoreTime) {
    final recipe = o.recipe;
    final rules = state.rules;
    // Menu items list no allergens or diet, so a student with a rule cannot
    // be told they are fine.
    final dietOk = recipe != null
        ? rules.allows(recipe)
        : rules.diet == Diet.any && rules.avoid.isEmpty;
    if (!dietOk) return Exclusion.diet;
    if (recipe != null && !recipe.meals.contains(mealAt(state.now().hour))) {
      return Exclusion.meal;
    }
    final price = o.price;
    if (price == null || (state.budgetLeft > 0 && price > state.budgetLeft)) {
      return Exclusion.budget;
    }
    if (o.venue case final venue? when !state.openNow(venue).open) {
      return Exclusion.closed;
    }
    final needed = (o.minutes ?? 999) + o.walkFrom(state.home);
    if (!ignoreTime && _minutesToClass != null && needed > s.minutesFree) {
      return Exclusion.time;
    }
    return null;
  }

  /// Set [ignoreTime] for food after the next class.
  Recommendations recommend({bool ignoreTime = false}) {
    final s = situation;
    final excluded = <Exclusion, int>{};
    final allowed = <(FoodOption, Map<String, double>)>[];
    for (final option in [
      ...state.deals.map(FoodOption.deal),
      ...SampleRecipes.all.map(FoodOption.recipe),
    ]) {
      final reason = _excluded(option, s, ignoreTime);
      if (reason != null) {
        excluded.update(reason, (n) => n + 1, ifAbsent: () => 1);
        continue;
      }
      allowed.add((option, _features(option, s)));
    }
    final average = {
      if (allowed.isNotEmpty)
        for (final name in rankingWeights.keys)
          name: allowed.map((a) => a.$2[name]!).average,
    };
    final items = [
      for (final (option, features) in allowed)
        _compare(option, {
          for (final MapEntry(key: name, value: x) in features.entries)
            name: x - average[name]!,
        }),
    ]..sort((a, b) => b.score.compareTo(a.score));
    return Recommendations(items, excluded, minutesFree: _minutesToClass);
  }

  Recommendation _compare(FoodOption option, Map<String, double> differences) =>
      Recommendation(option, differences, {
        for (final MapEntry(key: name, value: x) in differences.entries)
          name: (rankingWeights[name]! + (state.taste[name] ?? 0)) * x,
      });

  Map<String, double> _features(FoodOption o, Situation s) {
    final weekAgo = state.now().subtract(const Duration(days: 7));
    return rankingFeatures(
      s,
      price: o.price ?? 0,
      protein: o.protein ?? 0,
      calories: o.calories ?? 0,
      minutes: o.minutes ?? 0,
      walk: o.walkFrom(state.home),
      warm: o.warm,
      cooked: o.cooked,
      saved: state.favorites.contains(o.id),
      eatenLately: state.mealLogs
          .where((m) => m.at.isAfter(weekAgo) && m.recipeId == o.id)
          .length,
    );
  }

  /// Moves the student's own weights a little toward, or away from, [r].
  void learn(Recommendation r, {required bool more}) {
    const step = 0.15;
    const furthest = 1.0;
    state.usage.add(more ? UsageCount.liked : UsageCount.disliked);
    state.setTaste({
      ...state.taste,
      for (final name in _learned)
        name: ((state.taste[name] ?? 0) +
                (more ? step : -step) * r.differences[name]!)
            .clamp(-furthest, furthest),
    });
  }

  /// Taste can change these. It cannot change limits, goals or the weather.
  static const _learned = [
    'price',
    'protein',
    'energy',
    'time',
    'walk',
    'cooked',
  ];
}
