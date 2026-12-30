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
    final balance = state.diningBalance;
    final left = balance - plan.diningDollarCost;
    final visits = plan.venueVisits;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dining dollars for this week',
                  style: BBText.h3.copyWith(color: c.ink)),
              const SizedBox(height: 4),
              Text(
                  'BargainByte cannot see your campus account. Set the amount '
                  'yourself.',
                  style: BBText.caption.copyWith(color: c.muted)),
              Row(children: [
                Text('\$${balance.toStringAsFixed(0)}',
                    style: BBText.h1.copyWith(color: c.ink)),
                Expanded(
                  child: Slider(
                    value: balance.clamp(0, 250),
                    max: 250,
                    divisions: 50,
                    label: '\$${balance.toStringAsFixed(0)}',
                    semanticFormatterCallback: (v) =>
                        '${v.round()} dining dollars',
                    onChanged: state.setDiningBalance,
                  ),
                ),
              ]),
              Text(
                left >= 0
                    ? '\$${left.toStringAsFixed(2)} left after the planned '
                        'campus meals.'
                    : '\$${(-left).toStringAsFixed(2)} short. Lower the weekly '
                        'budget or cook more meals at home.',
                style: BBText.bodyStrong
                    .copyWith(color: left >= 0 ? c.good : c.warn),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Where you will eat',
                  style: BBText.h3.copyWith(color: c.ink)),
              const SizedBox(height: 8),
              if (visits.isEmpty)
                Text('Every planned meal is cooked at home.',
                    style: BBText.body.copyWith(color: c.muted)),
              for (final MapEntry(key: venue, value: count) in visits)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Icon(Icons.storefront_outlined, size: 20, color: c.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(venue.name,
                          style: BBText.body.copyWith(color: c.ink)),
                    ),
                    Text(count == 1 ? '1 visit' : '$count visits',
                        style: BBText.body.copyWith(color: c.muted)),
                  ]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
