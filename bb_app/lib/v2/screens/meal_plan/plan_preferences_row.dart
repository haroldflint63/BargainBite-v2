import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/choice_field.dart';
import '../../widgets/responsive_grid.dart';

/// Goal, weekly budget and home-cooking controls.
class PlanPreferencesRow extends StatelessWidget {
  const PlanPreferencesRow({super.key});

  static const _budgets = [30.0, 45.0, 60.0, 80.0, 100.0, 150.0];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final budgets = {..._budgets, state.weeklyBudget}.toList()..sort();
    final ink = BBText.body.copyWith(color: c.ink);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ResponsiveGrid(minColumnWidth: 140, children: [
          ChoiceField(
            label: 'Goal',
            value: state.goal,
            options: {for (final g in MealGoal.values) g: g.label},
            onChanged: state.setGoal,
          ),
          ChoiceField(
            label: 'Weekly budget',
            value: state.weeklyBudget,
            options: {
              for (final b in budgets) b: '\$${b.toStringAsFixed(0)}',
            },
            onChanged: state.setWeeklyBudget,
          ),
        ]),
        const SizedBox(height: 4),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Cook at home when there is time', style: ink),
          value: state.preferDormCooking,
          onChanged: state.setPreferDormCooking,
        ),
      ]),
    );
  }
}
