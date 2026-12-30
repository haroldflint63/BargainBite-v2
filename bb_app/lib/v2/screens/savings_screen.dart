import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/student_data.dart';
import '../router.dart';
import '../theme/bb_theme.dart';
import '../widgets/bar_chart.dart';
import '../widgets/bb_widgets.dart';
import 'recipes/log_meal_panel.dart';

/// Spending and savings, counted only from meals the student logged.
class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  static const _weeks = 8;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final logs = state.mealLogs;
    final compared = logs.where((m) => m.usualCents != null).toList();
    final saved = compared.fold(0, (sum, m) => sum + m.savedCents) / 100;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            const PageHeader(
                'Savings', 'What you spent, from the meals you logged.'),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: () => LogMealPanel.show(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Log a meal'),
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(saved < 0 ? 'Spent above your usual' : 'Saved so far',
                      style: BBText.caption.copyWith(color: c.muted)),
                  Text('\$${saved.abs().toStringAsFixed(2)}',
                      style: BBText.display.copyWith(color: c.ink)),
                  const SizedBox(height: 8),
                  Text(
                    compared.isEmpty
                        ? 'Savings are the price you usually pay minus what you '
                            'paid. Enter both when you log a meal.'
                        : 'The price you usually pay, which you entered, minus '
                            'what you paid. Counts ${compared.length} of '
                            '${logs.length} logged meals.',
                    style: BBText.body.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (logs.isEmpty)
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No meals logged',
                message: 'Log a meal, or open a recipe and choose "I made '
                    'this".',
                actionLabel: 'Find a recipe',
                onAction: () => context.read<AppNav>().open(AppPage.recipes),
              )
            else ...[
              _weekly(state, c),
              const SizedBox(height: 16),
              _history(context, state, c),
            ],
            const SizedBox(height: 16),
            _planned(state, c),
          ],
        ),
      ),
    );
  }

  Widget _weekly(BBAppState state, BBColors c) {
    final monday = mondayOf(state.now());
    final starts = [
      for (var i = _weeks - 1; i >= 0; i--)
        DateTime(monday.year, monday.month, monday.day - 7 * i),
    ];
    double spent(DateTime start) {
      final end = DateTime(start.year, start.month, start.day + 7);
      return state.mealLogs
              .where((m) => !m.at.isBefore(start) && m.at.isBefore(end))
              .fold(0, (sum, m) => sum + m.cents) /
          100;
    }

    return GlassCard(
      child: BarChart(
        title: 'Spending by week',
        limit: state.weeklyBudget,
        limitLabel: 'Budget now',
        format: (v) => '\$${v.toStringAsFixed(2)}',
        bars: [
          for (final start in starts)
            (label: '${start.month}/${start.day}', value: spent(start)),
        ],
      ),
    );
  }

  Widget _history(BuildContext context, BBAppState state, BBColors c) =>
      GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Logged meals', style: BBText.h3.copyWith(color: c.ink)),
            const SizedBox(height: 8),
            for (final m in state.mealLogs.take(30))
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name, style: BBText.body.copyWith(color: c.ink)),
                      Text(
                        '${m.at.month}/${m.at.day}, '
                        '${formatMinute(m.at.hour * 60 + m.at.minute)}'
                        '${m.diningDollars ? ', dining dollars' : ''}',
                        style: BBText.caption.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
                Text('\$${(m.cents / 100).toStringAsFixed(2)}',
                    style: BBText.bodyStrong.copyWith(color: c.ink)),
                IconButton(
                  tooltip: 'Delete ${m.name}',
                  icon: Icon(Icons.delete_outline_rounded,
                      size: 20, color: c.muted),
                  onPressed: () {
                    state.removeMealLog(m.id);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: const Text('Meal deleted.'),
                      action: SnackBarAction(
                          label: 'Undo', onPressed: () => state.logMeal(m)),
                    ));
                  },
                ),
              ]),
          ],
        ),
      );

  /// What the plan could save, kept apart from savings that happened.
  Widget _planned(BBAppState state, BBColors c) {
    final plan = state.weekPlan;
    const venues = CsunDining.venues;
    final average =
        venues.fold<double>(0, (sum, v) => sum + v.avgPrice) / venues.length;
    final difference = plan.meals.length * average - plan.totalCost;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DataTag(DataKind.estimated),
          const SizedBox(height: 10),
          Text(
            'This week\'s plan costs about \$${plan.totalCost.toStringAsFixed(2)}, '
            '${difference >= 0 ? '\$${difference.toStringAsFixed(2)} less' : '\$${(-difference).toStringAsFixed(2)} more'} '
            'than buying all ${plan.meals.length} meals on campus.',
            style: BBText.bodyStrong.copyWith(color: c.ink),
          ),
          const SizedBox(height: 6),
          Text(
            'The comparison uses \$${average.toStringAsFixed(2)}, our estimate '
            'of an average campus meal. It is not counted in your savings.',
            style: BBText.caption.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }
}
