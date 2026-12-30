import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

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
      child: Column(children: [
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<MealGoal>(
              value: state.goal,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Goal'),
              items: [
                for (final g in MealGoal.values)
                  DropdownMenuItem(value: g, child: Text(g.label, style: ink)),
              ],
              onChanged: (g) => state.setGoal(g!),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<double>(
              value: state.weeklyBudget,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Weekly budget'),
              items: [
                for (final b in budgets)
                  DropdownMenuItem(
                    value: b,
                    child: Text('\$${b.toStringAsFixed(0)}', style: ink),
                  ),
              ],
              onChanged: (b) => state.setWeeklyBudget(b!),
            ),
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
