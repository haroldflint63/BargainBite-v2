// Compares the budget planner with an exact solver on random requests that
// were not used while building it. The requests are generated, not real.
//
//   WRITE_PROBLEMS=/tmp/p.json flutter test evals/budget_eval_test.dart
//   python ../tools/optimizer/exact.py /tmp/p.json evals/results/budget_exact.json
//   flutter test evals/budget_eval_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/planner/budget_planner.dart';
import 'package:flutter_test/flutter_test.dart';

const _seed = 20261229;
const _cases = 20;

BudgetRequest _request(Random random) {
  T pick<T>(List<T> from) => from[random.nextInt(from.length)];
  return BudgetRequest(
    budgetCents: 1000000,
    days: 2 + random.nextInt(6),
    meals: pick(const [
      ['dinner'],
      ['lunch', 'dinner'],
      ['breakfast', 'dinner'],
      ['breakfast', 'lunch', 'dinner'],
    ]),
    minProteinPerDay: pick(const [0, 0, 30, 50]),
    maxRepeats: 2 + random.nextInt(3),
    rules: FoodRules(
      equipment: random.nextInt(4) == 0
          ? Equipment.values.toSet()
          : FoodRules.defaultEquipment,
      diet: pick(const [Diet.any, Diet.any, Diet.vegetarian, Diet.vegan]),
      avoid: pick(const [
        <Allergen>{},
        <Allergen>{},
        {Allergen.peanuts},
        {Allergen.milk},
      ]),
    ),
  );
}

void main() {
  test('budget planner against the exact minimum', () {
    final random = Random(_seed);
    final requests = [for (var i = 0; i < _cases; i++) _request(random)];
    if (Platform.environment['WRITE_PROBLEMS'] case final path?) {
      File(path).writeAsStringSync(jsonEncode({
        for (final (i, r) in requests.indexed)
          '$i': BudgetPlanner(r).toProblem(),
      }));
      return;
    }
    final exact =
        jsonDecode(File('evals/results/budget_exact.json').readAsStringSync())
            as Map<String, dynamic>;
    final gaps = <double>[];
    final times = <int>[];
    var impossible = 0, unproven = 0, missed = 0;
    for (final (i, r) in requests.indexed) {
      final clock = Stopwatch()..start();
      final result = BudgetPlanner(r).plan();
      times.add(clock.elapsedMilliseconds);
      final best = exact['$i'] as Map;
      if (best['cents'] == null) {
        impossible++;
        expect(result, isA<NoBudgetPlan>());
      } else if (result is! BudgetPlan) {
        missed++;
      } else if (best['proven'] != true) {
        unproven++;
      } else {
        gaps.add(result.checkoutCents / (best['cents'] as int) - 1);
      }
    }
    gaps.sort();
    times.sort();
    double percent(double v) => (v * 1000).round() / 10;
    final summary = {
      'data': 'generated requests, seed $_seed',
      'requests': _cases,
      'impossible_and_reported_as_such': impossible,
      'possible_but_no_plan_found': missed,
      'not_proven_by_solver': unproven,
      'compared': gaps.length,
      'exact_minimum_found': gaps.where((g) => g < 1e-9).length,
      'mean_gap_percent':
          percent(gaps.fold(0.0, (a, b) => a + b) / gaps.length),
      'worst_gap_percent': percent(gaps.last),
      'median_ms': times[times.length ~/ 2],
      'slowest_ms': times.last,
    };
    const encoder = JsonEncoder.withIndent('  ');
    File('evals/results/budget.json')
        .writeAsStringSync('${encoder.convert(summary)}\n');
    // ignore: avoid_print
    print(encoder.convert(summary));
  });
}
