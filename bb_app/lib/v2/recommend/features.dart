import 'dart:math';

import '../data/models.dart';

/// The moment a student is choosing food.
class Situation {
  const Situation({
    required this.mealBudget,
    required this.minutesFree,
    this.goal = MealGoal.balanced,
    this.feelsLike = 68,
    this.badWeather = 0,
  });

  /// How unpleasant a walk is, from 0 to 1.
  static double badWeatherFrom({
    required double feelsLike,
    required bool raining,
  }) =>
      [
        raining ? 1.0 : 0.0,
        ((feelsLike - 90) / 13).clamp(0.0, 1.0),
        ((45 - feelsLike) / 15).clamp(0.0, 1.0),
      ].reduce(max);

  /// Dollars left for one meal.
  final double mealBudget;
  final int minutesFree;
  final MealGoal goal;

  /// Degrees Fahrenheit. The default is mild, so it changes nothing.
  final double feelsLike;
  final double badWeather;
}

/// Numbers that describe one option in one situation.
///
/// Keep this the same as `features()` in tools/ml/train.py. The test compares
/// the two on shared cases.
Map<String, double> rankingFeatures(
  Situation s, {
  required double price,
  required int protein,
  required int calories,
  required int minutes,
  required int walk,
  required bool? warm,
  required bool cooked,
  required bool saved,
  required int eatenLately,
}) {
  final priceShare = (price / max(s.mealBudget, 1)).clamp(0.0, 3.0);
  final proteinShare = min(protein, 60) / 25;
  final walkTens = walk / 10;
  double when(bool on) => on ? 1.0 : 0.0;
  return {
    'price': priceShare,
    'protein': proteinShare,
    'energy': min(calories, 1000) / 600,
    'time': (minutes / max(s.minutesFree, 5)).clamp(0.0, 2.0),
    'walk': walkTens,
    'bad_weather_walk': walkTens * s.badWeather,
    'warm_meal_when_cold':
        when(warm == true) * ((60 - s.feelsLike) / 20).clamp(0.0, 1.0),
    'cold_meal_when_hot':
        when(warm == false) * ((s.feelsLike - 80) / 20).clamp(0.0, 1.0),
    'saved': when(saved),
    'eaten_lately': min(eatenLately, 3) / 3,
    'cooked': when(cooked),
    'protein_goal': proteinShare * when(s.goal == MealGoal.highProtein),
    'price_goal': priceShare * when(s.goal == MealGoal.cheapest),
  };
}
