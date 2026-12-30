import 'dart:convert';

import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/food_names.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/planner/week_planner.dart';
import 'package:bb_app/v2/services/week_coach_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Two long blocks with a short break, so lunch on Monday is on campus.
final _plan = WeekPlanner(
  classes: const [
    ClassBlock(
      id: '1',
      label: 'COMP 380',
      day: 0,
      startHour: 8,
      endHour: 12,
      location: CampusBuilding.jacarandaHall,
    ),
    ClassBlock(
      id: '2',
      label: 'COMP 380L',
      day: 0,
      startHour: 13,
      endHour: 17,
      location: CampusBuilding.jacarandaHall,
    ),
  ],
  goal: MealGoal.balanced,
  preferDorm: true,
).plan();

final _facts =
    weekFacts(_plan, diningBalance: 80, weeklyBudget: 60, goal: 'Balanced');

void main() {
  final (day, meal) = [
    for (final (day, meals) in _plan.days.indexed)
      for (final meal in meals)
        if (meal is CampusMeal) (day, meal),
  ].first;
  final time = formatMinute(meal.minute);
  final weekday = WeekPlan.longDayNames[day];
  final recipe = _plan.dormMeals.first.recipe;

  test('the model hears about meals and money, but not about classes', () {
    expect(_facts, contains(_plan.diningPacing(80)));
    expect(_facts, contains('$time: eat at ${meal.title}'));
    expect(_facts, contains('${recipe.name}: ${recipe.tip}'));
    expect(_facts, isNot(contains('COMP 380')));
    // The server accepts 8,000 characters.
    expect(_facts.length, lessThan(7000));
  });

  test('advice that follows the plan can be shown', () {
    for (final advice in [
      '• ${_plan.diningPacing(80)}\n'
          '• Enjoy ${meal.title} on $weekday at $time.\n'
          '• ${recipe.name}: ${recipe.tip}',
      '• Eat at ${meal.title} (${WeekPlan.dayNames[day]}, $time).',
      '• Your week is planned.',
    ]) {
      expect(problemsInAdvice(advice, _plan, _facts), isEmpty, reason: advice);
    }
  });

  test('advice with a wrong day, time, amount or food is not shown', () {
    final otherTime = formatMinute(meal.minute + 5);
    final free = [
      for (final (other, meals) in _plan.days.indexed)
        if (!meals.any((m) => m.title == meal.title))
          WeekPlan.longDayNames[other],
    ].first;
    for (final advice in [
      '• Enjoy ${meal.title} on $free.',
      '• Enjoy ${meal.title} on $weekday at $otherTime.',
      '• You will save \$41.37 this week.',
      '• Add chia seeds and almond milk to ${recipe.name}.',
      '• ${recipe.name} is nut-free.',
    ]) {
      expect(problemsInAdvice(advice, _plan, _facts), isNotEmpty,
          reason: advice);
    }
  });

  test('the service returns checked advice only', () async {
    Future<String?> advise(String text) => WeekCoachService(
          proxyUrl: 'https://app.test/api/ai',
          client: MockClient((_) async => http.Response.bytes(
              utf8.encode(jsonEncode({
                'choices': [
                  {
                    'message': {'content': text}
                  }
                ]
              })),
              200)),
        ).advise(_plan, _facts);
    expect(await advise('• Your week is planned.'), '• Your week is planned.');
    expect(await advise('• Lunch is at 3:47 AM.'), isNull);
    expect(await advise('• Your week is planned.\n• (No recipe tips to list.)'),
        '• Your week is planned.');
  });

  test('finds the foods in a sentence', () {
    expect(foodsIn('Top the oats with a banana and peanut butter.'),
        containsAll(['rolled oats', 'bananas', 'peanut butter']));
    expect(foodsIn('Your week is planned.'), isEmpty);
  });
}
