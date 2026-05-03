import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/models.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';

class MealPlanScreen extends StatelessWidget {
  const MealPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final plan = state.buildPlan();

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text('Today on campus',
                style: BBText.h1.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text('Built for ${state.budget.label}/day · ${state.goal.label}',
                style: BBText.body.copyWith(color: c.muted)),
            const SizedBox(height: 20),
            _summary(plan, c),
            const SizedBox(height: 20),
            Text('Budget',
                style: BBText.h3.copyWith(color: c.ink)),
            const SizedBox(height: 10),
            _budgetRow(context, state, c),
            const SizedBox(height: 24),
            Text('Your day',
                style: BBText.h3.copyWith(color: c.ink)),
            const SizedBox(height: 10),
            for (final meal in plan.meals) ...[
              _MealCard(meal: meal),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 16),
            GradientButton(
              label: 'Save my day plan',
              icon: Icons.bookmark_rounded,
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Plan saved.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(WeeklyPlan plan, BBColors c) {
    return GlassCard(
      elevated: true,
      gradient: const LinearGradient(
        colors: [BBTokens.matadorBlack, Color(0xFF1F2026)],
      ),
      borderColor: Colors.transparent,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TOTAL FOR TODAY',
              style: TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2)),
          const SizedBox(height: 6),
          Text('\$${plan.totalCost.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 44,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.5,
                height: 1,
              )),
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.trending_down_rounded,
                color: BBTokens.successGreen, size: 16),
            const SizedBox(width: 4),
            Text(
              '\$${plan.savingsVsBudget.abs().toStringAsFixed(2)} '
                  '${plan.savingsVsBudget >= 0 ? "under" : "over"} budget',
              style: const TextStyle(
                  color: BBTokens.successGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _budgetRow(BuildContext context, BBAppState state, BBColors c) {
    return Row(
      children: BudgetTier.values.map((b) {
        final active = state.budget == b;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
                right: b != BudgetTier.values.last ? 8 : 0),
            child: GestureDetector(
              onTap: () => state.setBudget(b),
              child: AnimatedContainer(
                duration: BBTokens.fast,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: active ? c.ink : c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: active ? c.ink : c.divider),
                ),
                alignment: Alignment.center,
                child: Text(
                  b.label,
                  style: BBText.bodyStrong.copyWith(
                    color: active
                        ? (Theme.of(context).brightness == Brightness.dark
                            ? Colors.black
                            : Colors.white)
                        : c.ink,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal});
  final Meal meal;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Text(meal.emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(meal.name,
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
              const SizedBox(height: 2),
              Text(
                meal.deals.map((d) => d.store.name).toSet().join(' · '),
                style: BBText.caption.copyWith(color: c.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Text('\$${meal.cost.toStringAsFixed(2)}',
            style: BBText.h3.copyWith(color: c.ink)),
      ]),
    );
  }
}
