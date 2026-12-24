import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Goal, daily budget and dorm-cooking controls.
class PlanPreferencesRow extends StatelessWidget {
  const PlanPreferencesRow({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    return Row(children: [
      Expanded(
        child: GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('GOAL',
                  style: BBText.caption.copyWith(
                      color: c.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8)),
              const SizedBox(height: 6),
              DropdownButtonHideUnderline(
                child: DropdownButton<MealGoal>(
                  value: state.goal,
                  isDense: true,
                  isExpanded: true,
                  items: MealGoal.values
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Row(children: [
                              Icon(g.icon, size: 14, color: c.ink),
                              const SizedBox(width: 6),
                              Flexible(
                                  child: Text(g.label,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          BBText.body.copyWith(color: c.ink))),
                            ]),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) state.setGoal(v);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CASH / DAY',
                  style: BBText.caption.copyWith(
                      color: c.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8)),
              const SizedBox(height: 6),
              DropdownButtonHideUnderline(
                child: DropdownButton<BudgetTier>(
                  value: state.budget,
                  isDense: true,
                  isExpanded: true,
                  items: BudgetTier.values
                      .map((b) => DropdownMenuItem(
                            value: b,
                            child: Text(b.label,
                                style: BBText.body.copyWith(color: c.ink)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) state.setBudget(v);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(width: 10),
      _DormToggle(state: state, c: c),
    ]);
  }
}

class _DormToggle extends StatelessWidget {
  const _DormToggle({required this.state, required this.c});
  final BBAppState state;
  final BBColors c;

  @override
  Widget build(BuildContext context) {
    final on = state.preferDormCooking;
    return GestureDetector(
      onTap: () => state.setPreferDormCooking(!on),
      child: AnimatedContainer(
        duration: BBTokens.fast,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: on ? c.brand.withValues(alpha: 0.12) : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? c.brand : c.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DORM',
                style: BBText.caption.copyWith(
                    color: c.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8)),
            const SizedBox(height: 6),
            Row(children: [
              Icon(Icons.kitchen_rounded,
                  size: 16, color: on ? c.brand : c.muted),
              const SizedBox(width: 4),
              Text(on ? 'On' : 'Off',
                  style: BBText.body.copyWith(
                      color: on ? c.brand : c.muted,
                      fontWeight: FontWeight.w800)),
            ]),
          ],
        ),
      ),
    );
  }
}
