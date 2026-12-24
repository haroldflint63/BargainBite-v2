import 'package:flutter/material.dart';

import '../../data/csun_data.dart';
import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// The next meal in the student's week plan.
class NextMealCard extends StatelessWidget {
  const NextMealCard({
    super.key,
    required this.plan,
    required this.now,
    required this.onTap,
  });

  final WeekPlan plan;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final next = plan.nextMeal(now);
    if (next == null) return const SizedBox.shrink();
    final c = BBColors.of(context);
    final meal = next.meal;
    final day = next.day == now.weekday - 1
        ? 'Today'
        : next.day == now.weekday % 7
            ? 'Tomorrow'
            : WeekPlan.dayNames[next.day];
    return Semantics(
      button: true,
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text('YOUR NEXT MEAL',
                    style: BBText.overline.copyWith(color: c.muted)),
              ),
              Icon(Icons.arrow_forward_rounded, size: 18, color: c.muted),
            ]),
            const SizedBox(height: 10),
            Text(meal.title, style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 6),
            Text(
              '$day at ${formatHour(meal.hour)} · ${meal.mealName} · '
              '\$${meal.cost.toStringAsFixed(2)}',
              style: BBText.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: 4),
            Text(
              switch (meal) {
                DormMeal(:final recipe) =>
                  'Cook in your dorm, ${recipe.minutes} min',
                CampusMeal(:final venue, :final walkMinutes) =>
                  '${venue.location.label}, $walkMinutes min walk',
              },
              style: BBText.body.copyWith(color: c.muted),
            ),
          ],
        ),
      ),
    );
  }
}
