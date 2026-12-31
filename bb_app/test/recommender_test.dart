import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/recommend/features.dart';
import 'package:bb_app/v2/recommend/ranking_weights.g.dart';
import 'package:bb_app/v2/recommend/recommender.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Forecast extends ForecastService {
  _Forecast(this.degrees);
  final int degrees;

  @override
  Future<Forecast?> today() async => Forecast(
        temperature: degrees,
        code: 0,
        isDay: true,
        hours: [
          for (var h = 0; h < 24; h++)
            HourForecast(hour: h, temperature: degrees, rainChance: 0),
        ],
      );
}

/// A Monday. The example schedule has classes at 9:00 and 13:00.
BBAppState _at(int hour, [int minute = 0, ForecastService? forecast]) =>
    BBAppState(
        forecast: forecast, clock: () => DateTime(2026, 9, 14, hour, minute));

void main() {
  test('Dart computes the same features and scores as the training code', () {
    final file = File('test/fixtures/ranking_cases.json');
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final names = (json['features'] as List).cast<String>();
    expect(rankingWeights.keys, names);
    for (final item in (json['cases'] as List).cast<Map<String, dynamic>>()) {
      final o = item['option'] as Map<String, dynamic>;
      final s = item['situation'] as Map<String, dynamic>;
      final features = rankingFeatures(
        Situation(
          mealBudget: (s['meal_budget'] as num).toDouble(),
          minutesFree: s['minutes_free'] as int,
          goal: MealGoal.values.byName(s['goal'] as String),
          feelsLike: (s['feels_like'] as num).toDouble(),
          badWeather: (s['bad_weather'] as num).toDouble(),
        ),
        price: (o['price'] as num).toDouble(),
        protein: (o['protein'] as num).round(),
        calories: (o['calories'] as num).round(),
        minutes: o['minutes'] as int,
        walk: o['walk'] as int,
        warm: o['warm'] as bool?,
        cooked: o['cooked'] as bool,
        saved: o['saved'] as bool,
        eatenLately: o['eaten_lately'] as int,
      );
      final expected = (item['features'] as List).cast<num>();
      for (final (i, name) in names.indexed) {
        expect(features[name], closeTo(expected[i], 1e-5), reason: name);
      }
      final score = names.fold<double>(
          0, (sum, n) => sum + features[n]! * rankingWeights[n]!);
      expect(score, closeTo(item['score'] as num, 1e-3));
    }
  });

  test('no suggestion breaks a limit, whatever its score', () {
    final state = _at(12)
      ..setRules(
        equipment: {Equipment.fridge, Equipment.microwave},
        diet: Diet.vegetarian,
        avoid: {Allergen.milk, Allergen.peanuts},
      );
    final found = Recommender(state).recommend();
    expect(found.items, isNotEmpty);
    for (final item in found.items) {
      final recipe = item.option.recipe;
      expect(recipe, isNotNull, reason: 'menu items list no allergens');
      expect(state.rules.conflict(recipe!), isNull, reason: recipe.name);
      expect(recipe.meals, contains('lunch'));
      expect(item.option.minutes, lessThanOrEqualTo(60));
    }
    expect(found.excluded[Exclusion.diet], greaterThan(0));
  });

  test('nothing is suggested that takes longer than the time before class', () {
    final found = Recommender(_at(8, 50)).recommend();
    expect(found.minutesFree, 10);
    for (final item in found.items) {
      expect(item.option.minutes! + item.option.walkFrom(_at(8).home),
          lessThanOrEqualTo(10));
    }
  });

  test('warm food ranks higher when it is cold', () async {
    Future<double> warmShare(int degrees) async {
      final state = _at(18, 0, _Forecast(degrees));
      await state.refreshForecast();
      final top = Recommender(state).recommend().items.take(15);
      return top.where((r) => r.option.warm ?? false).length / 15;
    }

    expect(await warmShare(35), greaterThan(await warmShare(100)));
  });

  test('what every option shares is never a reason', () async {
    // A mild day and a student without a protein or price goal.
    final state = _at(12, 0, _Forecast(72))..setGoal(MealGoal.balanced);
    await state.refreshForecast();
    final items = Recommender(state).recommend().items;
    expect(items.length, greaterThan(5));
    for (final item in items) {
      for (final name in [
        'protein_goal',
        'price_goal',
        'bad_weather_walk',
        'warm_meal_when_cold',
        'cold_meal_when_hot',
        'saved',
        'eaten_lately',
      ]) {
        expect(item.parts[name], closeTo(0, 1e-9), reason: name);
      }
      expect(
        [for (final reason in item.reasons()) reason.text]
            .where((text) => text.contains('goal') || text.contains('weather')),
        isEmpty,
      );
    }
    // The average option scores zero, so some help and some do not.
    expect(items.first.score, greaterThan(0));
    expect(items.last.score, lessThan(0));
  });

  test('the parts of a score add up, and feedback moves it', () {
    final state = _at(12);
    final recommender = Recommender(state);
    final first = recommender.recommend().items.first;
    expect(
        first.parts.values.reduce((a, b) => a + b), closeTo(first.score, 1e-9));
    expect(first.reasons(), isNotEmpty);

    recommender.learn(first, more: true);
    final after = recommender
        .recommend()
        .items
        .firstWhere((r) => r.option.id == first.option.id);
    expect(after.score, greaterThan(first.score));
    for (var i = 0; i < 100; i++) {
      recommender.learn(first, more: false);
    }
    expect(state.taste.values.every((v) => v.abs() <= 1), isTrue);
  });
}
