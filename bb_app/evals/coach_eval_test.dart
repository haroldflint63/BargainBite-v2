// How often the week coach's advice can be shown. Costs tokens, so CI does not
// run it.
//
//   node scripts/dev_server.mjs &
//   cd bb_app && flutter test evals/coach_eval_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/planner/week_planner.dart';
import 'package:bb_app/v2/services/week_coach_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'same_origin_client.dart';

/// Groq's free plan allows 8,000 tokens a minute, and a week takes about 1,500.
/// Once its 100 requests a day are used up, one more is allowed every 15
/// minutes: add --dart-define=EVAL_PAUSE=900.
const _pause =
    Duration(seconds: int.fromEnvironment('EVAL_PAUSE', defaultValue: 15));

ClassBlock _class(int day, int start, int end) => ClassBlock(
      id: '$day-$start',
      label: 'COMP $start',
      day: day,
      startHour: start,
      endHour: end,
      location: CampusBuilding.jacarandaHall,
    );

final _schedules = {
  'no classes': <ClassBlock>[],
  'short breaks': [
    for (final day in [0, 2]) ...[_class(day, 9, 11), _class(day, 12, 14)],
  ],
  'evening classes': [
    for (final day in [1, 3]) _class(day, 16, 20),
  ],
  'one long day': [_class(4, 8, 12), _class(4, 13, 18)],
};

const _settings = [
  (goal: MealGoal.balanced, dorm: true, balance: 80.0, budget: 60.0),
  (goal: MealGoal.cheapest, dorm: true, balance: 10.0, budget: 35.0),
  (goal: MealGoal.highProtein, dorm: true, balance: 40.0, budget: 90.0),
  (goal: MealGoal.balanced, dorm: false, balance: 120.0, budget: 150.0),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test('coach evals', () async {
    final ai = AiProxyClient(
        baseUrl: '$evalServer/api/ai', client: SameOriginClient());
    final refused = <String, List<String>>{};
    final times = <int>[];
    var noAnswer = 0;
    for (final MapEntry(key: name, value: classes) in _schedules.entries) {
      for (final s in _settings) {
        final plan =
            WeekPlanner(classes: classes, goal: s.goal, preferDorm: s.dorm)
                .plan();
        final facts = weekFacts(plan,
            diningBalance: s.balance,
            weeklyBudget: s.budget,
            goal: s.goal.label);
        await Future<void>.delayed(_pause);
        final watch = Stopwatch()..start();
        final answer = await ai.coach(facts);
        if (answer == null) {
          noAnswer++;
        } else {
          times.add(watch.elapsedMilliseconds);
          final advice = tidyAdvice(answer);
          final problems = problemsInAdvice(advice, plan, facts);
          if (problems.isNotEmpty) {
            refused['$name, ${s.goal.label}, ${s.dorm ? 'cooking' : 'campus'}'] =
                problems;
          }
          // ignore: avoid_print
          print('$name, ${s.goal.label}, ${watch.elapsedMilliseconds} ms\n'
              '$advice\n${problems.isEmpty ? 'SHOWN' : 'NOT SHOWN $problems'}\n');
        }
      }
    }
    ai.dispose();
    times.sort();
    expect(times, isNotEmpty, reason: 'The AI service did not answer.');
    File('evals/results/coach.json')
        .writeAsStringSync('${const JsonEncoder.withIndent('  ').convert({
          'data':
              'Weeks generated from 4 schedules and 4 settings, one run each',
          'date': DateTime.now().toIso8601String().substring(0, 10),
          'weeks': _schedules.length * _settings.length,
          'no_answer': noAnswer,
          'shown': times.length - refused.length,
          'median_ms': times[times.length ~/ 2],
          'slowest_ms': times.last,
          'answered_by': answeredBy,
          'not_shown': refused,
        })}\n');
  }, timeout: Timeout.none);
}
