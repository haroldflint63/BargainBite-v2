import 'package:http/http.dart' as http;

import '../../services/ai_proxy_client.dart';
import '../agent/facts.dart';
import '../agent/guardrails.dart';
import '../agent/plain_text.dart';
import '../data/csun_data.dart';
import '../data/food_names.dart';
import '../planner/week_planner.dart';

/// Three lines of advice for the week. A model writes them from [weekFacts],
/// and [problemsInAdvice] decides whether they can be shown.
class WeekCoachService {
  WeekCoachService({http.Client? client, String? proxyUrl})
      : _ai = AiProxyClient(client: client, baseUrl: proxyUrl);

  final AiProxyClient _ai;

  /// Null when the model does not answer or its advice does not fit [plan].
  Future<String?> advise(WeekPlan plan, String facts) async {
    final advice = tidyAdvice(await _ai.coach(facts) ?? '');
    return advice.isEmpty || problemsInAdvice(advice, plan, facts).isNotEmpty
        ? null
        : advice;
  }

  void dispose() => _ai.dispose();
}

final _noTips = RegExp(r'\bno (recipe )?tips?\b', caseSensitive: false);

/// [text] as the page shows it. Small models write "(No recipe tips to list.)"
/// where they were asked to leave the line out.
String tidyAdvice(String text) => plainText(text)
    .split('\n')
    .where((line) => !_noTips.hasMatch(line))
    .join('\n')
    .trim();

/// What the model is told about [plan]. Classes and names are left out,
/// because the advice does not need them.
String weekFacts(
  WeekPlan plan, {
  required double diningBalance,
  required double weeklyBudget,
  required String goal,
}) {
  String dollars(double amount) => '\$${amount.toStringAsFixed(2)}';
  final left = weeklyBudget - plan.totalCost;
  final meals = [
    for (final (day, meals) in plan.days.indexed)
      for (final meal in meals)
        (
          cost: meal.cost,
          text: '${WeekPlan.dayNames[day]} ${formatMinute(meal.minute)}: '
              '${meal is DormMeal ? 'cook' : 'eat at'} ${meal.title}, '
              '${dollars(meal.cost)}',
        ),
  ];
  final tips = [
    for (final recipe in {for (final meal in plan.dormMeals) meal.recipe})
      if (recipe.tip case final tip?) '${recipe.name}: $tip',
  ];
  return [
    'Goal: $goal.',
    'Dining dollars: ${plan.diningPacing(diningBalance)}',
    'Budget: The plan costs ${dollars(plan.totalCost)}, '
        '${dollars(left.abs())} ${left < 0 ? 'over' : 'under'} the weekly '
        'budget of ${dollars(weeklyBudget)}.',
    if (meals.isNotEmpty)
      'Most expensive meal: '
          '${meals.reduce((a, b) => b.cost > a.cost ? b : a).text}',
    'Meals:',
    for (final meal in meals) meal.text,
    if (tips.isNotEmpty) 'Recipe tips:',
    ...tips,
  ].join('\n');
}

final _days = [
  for (final name in WeekPlan.longDayNames)
    RegExp('\\b($name|${name.substring(0, 3)})s?\\b', caseSensitive: false),
];
final _time =
    RegExp(r'\b(\d{1,2})(?::(\d\d))?\s?([ap])\.?m\b', caseSensitive: false);

/// What is wrong with [advice]: anything that also counts as wrong in an
/// answer of the assistant, a day or time that the named meal does not have,
/// and foods that the facts do not mention, because the student may not be
/// able to eat them.
List<String> problemsInAdvice(String advice, WeekPlan plan, String facts) => [
      ...problemsIn(advice, Facts()..addText(facts)),
      for (final line in advice.split('\n'))
        if (!_fitsPlan(line, plan)) 'The plan has no such meal: $line',
      for (final food in foodsIn(advice).difference(foodsIn(facts)))
        'The facts do not mention $food.',
    ];

/// Whether one planned meal has each day, time and name in [line], and also
/// fits the rest of it.
bool _fitsPlan(String line, WeekPlan plan) {
  final days = {
    for (final (day, name) in _days.indexed)
      if (name.hasMatch(line)) day,
  };
  final times = {
    for (final m in _time.allMatches(line))
      (int.parse(m[1]!) % 12 + (m[3]!.toLowerCase() == 'p' ? 12 : 0)) * 60 +
          int.parse(m[2] ?? '0'),
  };
  if (days.isEmpty && times.isEmpty) return true;
  final lower = line.toLowerCase();
  final titles = {
    for (final meal in plan.meals)
      if (lower.contains(meal.title.toLowerCase())) meal.title,
  };
  final fitting = [
    for (final (day, meals) in plan.days.indexed)
      if (days.isEmpty || days.contains(day))
        for (final meal in meals)
          if ((times.isEmpty || times.contains(meal.minute)) &&
              (titles.isEmpty || titles.contains(meal.title)))
            (day, meal),
  ];
  return days.every((day) => fitting.any((m) => m.$1 == day)) &&
      times.every((time) => fitting.any((m) => m.$2.minute == time)) &&
      titles.every((title) => fitting.any((m) => m.$2.title == title));
}
