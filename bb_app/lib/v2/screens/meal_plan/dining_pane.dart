import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Dining-dollar balance and where the week's campus meals happen.
class DiningPane extends StatelessWidget {
  const DiningPane({super.key, required this.plan});

  final WeekPlan plan;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final remaining = state.diningBalance - plan.diningDollarCost;
    final visits = plan.venueVisits;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.credit_card_rounded, size: 18, color: c.brand),
                const SizedBox(width: 8),
                Text('Matador / dining dollars',
                    style: BBText.h3.copyWith(color: c.ink)),
              ]),
              const SizedBox(height: 4),
              Text('Set what you have to spend this week.',
                  style: BBText.caption.copyWith(color: c.muted)),
              const SizedBox(height: 14),
              Row(children: [
                Text('\$${state.diningBalance.toStringAsFixed(0)}',
                    style: BBText.h1.copyWith(color: c.ink)),
                const SizedBox(width: 10),
                Expanded(
                  child: Slider(
                    value: state.diningBalance.clamp(0, 250),
                    max: 250,
                    divisions: 50,
                    label: '\$${state.diningBalance.toStringAsFixed(0)}',
                    activeColor: c.brand,
                    onChanged: (v) => state.setDiningBalance(v),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: remaining >= 0
                      ? BBTokens.successGreen.withValues(alpha: 0.1)
                      : Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  Icon(
                      remaining >= 0
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      size: 18,
                      color: remaining >= 0
                          ? BBTokens.successGreen
                          : Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      remaining >= 0
                          ? '\$${remaining.toStringAsFixed(2)} left after this week\'s campus meals.'
                          : 'You\'re \$${(-remaining).toStringAsFixed(2)} over — try cooking 2 more dorm meals.',
                      style: BBText.caption.copyWith(color: c.ink),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.storefront_rounded, size: 18, color: c.ink),
                const SizedBox(width: 8),
                Text('Where your week takes you',
                    style: BBText.h3.copyWith(color: c.ink)),
              ]),
              const SizedBox(height: 12),
              if (visits.isEmpty)
                Text(
                  'No campus venues planned — you\'re all-dorm this week.',
                  style: BBText.caption.copyWith(color: c.muted),
                )
              else
                for (final e in visits)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: e.key.color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(Icons.restaurant_rounded,
                            size: 14, color: e.key.color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(e.key.name,
                            style: BBText.body.copyWith(color: c.ink)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.divider,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${e.value}× / wk',
                            style: BBText.caption.copyWith(
                                color: c.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 10)),
                      ),
                    ]),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
