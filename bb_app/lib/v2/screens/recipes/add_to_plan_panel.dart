import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../data/student_data.dart';
import '../../nav.dart';
import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Puts a recipe in the weekly plan, at a meal that has time for it.
class AddToPlanPanel extends StatelessWidget {
  const AddToPlanPanel(this.recipe, {super.key});

  final Recipe recipe;

  static Future<void> show(BuildContext context, Recipe recipe) =>
      showPanel(context, (_) => AddToPlanPanel(recipe));

  void _add(BuildContext context, int day, String meal) {
    final state = context.read<BBAppState>();
    final before =
        state.picks.where((p) => p.day == day && p.meal == meal).firstOrNull;
    state.pickMeal(MealPick(day: day, meal: meal, recipeId: recipe.id));
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: Text('${recipe.name} is planned for '
          '${WeekPlan.longDayNames[day]}, ${meal.toLowerCase()}.'),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => before == null
            ? state.removePick(day, meal)
            : state.pickMeal(before),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    final conflict = state.rules.conflict(recipe);
    final slots = state.slotsFor(recipe);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add to meal plan', style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(
              switch (slots) {
                _ when conflict != null =>
                  '$conflict. Change your profile if that is out of date.',
                [] => 'No free time in your week is long enough for this '
                    'recipe.',
                _ => 'These meals leave you time to make it. Your choice '
                    'repeats every week.',
              },
              style: BBText.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: 8),
            for (final (:day, :meal, :minute, :now) in slots)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                    '${WeekPlan.longDayNames[day]}, '
                    '${meal.toLowerCase()} at ${formatMinute(minute)}',
                    style: BBText.bodyStrong.copyWith(color: c.ink)),
                subtitle: Text(
                    now == null
                        ? 'Nothing planned yet'
                        : 'Now planned: ${now.title}',
                    style: BBText.caption.copyWith(color: c.muted)),
                trailing: Icon(Icons.add_rounded, color: c.link),
                onTap: () => _add(context, day, meal),
              ),
            if (slots.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton(
                  onPressed: () {
                    final nav = context.read<AppNav>();
                    Navigator.pop(context);
                    nav.open(conflict == null ? AppPage.plan : AppPage.profile);
                  },
                  child: Text(
                      conflict == null ? 'Open meal plan' : 'Open profile'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
