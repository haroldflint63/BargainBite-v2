import 'package:flutter/material.dart';

import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/motion.dart';

/// The planned cost of the week, split into cash and dining dollars.
class PlanSummaryCard extends StatelessWidget {
  const PlanSummaryCard({
    super.key,
    required this.plan,
    required this.diningBalance,
    required this.weeklyBudget,
  });

  final WeekPlan plan;
  final double diningBalance;
  final double weeklyBudget;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final left = weeklyBudget - plan.totalCost;
    final used = weeklyBudget == 0
        ? (plan.totalCost > 0 ? 1.0 : 0.0)
        : (plan.totalCost / weeklyBudget).clamp(0.0, 1.0);
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Planned this week, estimated',
              style: BBText.bodyStrong.copyWith(color: c.muted)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedMoney(plan.totalCost,
                style: BBText.display.copyWith(color: c.ink)),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: used),
              duration: BBTokens.slow,
              curve: Curves.easeOutCubic,
              builder: (context, shown, _) => LinearProgressIndicator(
                value: shown,
                minHeight: 8,
                color: left >= 0 ? c.good : c.warn,
                backgroundColor: c.divider,
                semanticsLabel: 'Share of the weekly budget planned',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            left >= 0
                ? '\$${left.toStringAsFixed(2)} under your '
                    '\$${weeklyBudget.toStringAsFixed(0)} budget'
                : '\$${(-left).toStringAsFixed(2)} over your '
                    '\$${weeklyBudget.toStringAsFixed(0)} budget',
            style:
                BBText.bodyStrong.copyWith(color: left >= 0 ? c.good : c.warn),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 28, runSpacing: 12, children: [
            _stat(c, 'Cash', plan.cashCost),
            _stat(c, 'Dining dollars', plan.diningDollarCost),
            _stat(c, 'Dining dollars left',
                diningBalance - plan.diningDollarCost),
          ]),
          const SizedBox(height: 12),
          Text(
            '${plan.meals.length} meals, ${plan.dormMeals.length} cooked at '
            'home.${plan.campusMeals.isEmpty ? '' : ' Campus meals use '
                'estimated opening hours. During breaks, check the map first.'}',
            style: BBText.caption.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }

  static Widget _stat(BBColors c, String label, double value) => MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: BBText.caption.copyWith(color: c.muted)),
            AnimatedMoney(value, style: BBText.h3.copyWith(color: c.ink)),
          ],
        ),
      );
}
