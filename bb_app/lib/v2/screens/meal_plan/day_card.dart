import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../nav.dart';
import '../../data/bb_state.dart';
import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/recipe_image.dart';

/// One day of the week: its classes and the meals planned around them.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.day,
    required this.expanded,
    required this.onTap,
    required this.classes,
    required this.slots,
    required this.onEditClass,
    required this.onRemoveClass,
  });

  /// 0 is Monday.
  final int day;
  final bool expanded;
  final VoidCallback onTap;
  final List<ClassBlock> classes;
  final List<MealSlot> slots;
  final ValueChanged<ClassBlock> onEditClass;
  final ValueChanged<ClassBlock> onRemoveClass;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final cost =
        '\$${slots.fold<double>(0, (sum, m) => sum + m.cost).toStringAsFixed(2)}';
    final large = BBBreakpoints.isLargeText(context);
    final today = [...classes]..sort((a, b) => a.start - b.start);
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            button: true,
            expanded: expanded,
            // Flutter does not pass `expanded` on to the browser yet.
            hint: expanded ? 'Expanded' : 'Collapsed',
            child: InkWell(
              borderRadius: BorderRadius.circular(BBTokens.r16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(WeekPlan.longDayNames[day],
                            style: BBText.h3.copyWith(color: c.ink)),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (today.isEmpty)
                              'No classes'
                            else
                              today.map((b) => b.label).join(', '),
                            '${slots.length} ${slots.length == 1 ? 'meal' : 'meals'}',
                            if (large) cost,
                          ].join(' · '),
                          style: BBText.caption.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  if (!large) ...[
                    const SizedBox(width: 12),
                    Text(cost, style: BBText.bodyStrong.copyWith(color: c.ink)),
                  ],
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: BBTokens.fast,
                    child: Icon(Icons.expand_more_rounded, color: c.muted),
                  ),
                ]),
              ),
            ),
          ),
          AnimatedSize(
            duration: BBTokens.fast,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final block in today) _classRow(c, block),
                        if (today.isNotEmpty) const SizedBox(height: 8),
                        if (slots.isEmpty)
                          Text('No gap is long enough for a meal.',
                              style: BBText.body.copyWith(color: c.muted)),
                        for (final slot in slots) _MealRow(day, slot),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _classRow(BBColors c, ClassBlock block) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(block.online ? Icons.videocam_outlined : Icons.school_outlined,
              size: 20, color: c.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title.isEmpty
                      ? block.label
                      : '${block.label}, ${block.title}',
                  style: BBText.bodyStrong.copyWith(color: c.ink),
                ),
                Text('${block.timeLabel} · ${block.placeLabel}',
                    style: BBText.caption.copyWith(color: c.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit ${block.label}',
            icon: Icon(Icons.edit_outlined, size: 20, color: c.muted),
            onPressed: () => onEditClass(block),
          ),
          IconButton(
            tooltip: 'Remove ${block.label}',
            icon: Icon(Icons.delete_outline_rounded, size: 20, color: c.muted),
            onPressed: () => onRemoveClass(block),
          ),
        ]),
      );
}

class _MealRow extends StatelessWidget {
  const _MealRow(this.day, this.slot);

  final int day;
  final MealSlot slot;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final (Widget picture, String details) = switch (slot) {
      DormMeal(:final recipe) => (
          RecipeImage(recipe),
          'Cook at home · ${recipeTime(recipe)}',
        ),
      CampusMeal(:final venue, :final walkMinutes) => (
          ColoredBox(
            color: c.divider,
            child: Icon(Icons.storefront_outlined, size: 20, color: c.muted),
          ),
          [
            venue.location.label,
            if (walkMinutes > 0) '$walkMinutes min walk',
            if (venue.acceptsDiningDollars) 'Takes dining dollars',
          ].join(' · '),
        ),
    };
    final next = slot.nextClass;
    final picked = switch (slot) {
      DormMeal(:final picked) => picked,
      CampusMeal() => false,
    };
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(BBTokens.r12),
          child: SizedBox.square(dimension: 52, child: picture),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${formatMinute(slot.minute)} · ${slot.mealName}',
                  style: BBText.caption.copyWith(color: c.muted)),
              Text(slot.title, style: BBText.bodyStrong.copyWith(color: c.ink)),
              Text(details, style: BBText.caption.copyWith(color: c.muted)),
              if (next != null && slot.minutesToNextClass! <= 120)
                Text(
                    '${next.label} starts ${slot.minutesToNextClass} minutes '
                    'later',
                    style: BBText.caption.copyWith(color: c.muted)),
              if (picked)
                Row(children: [
                  const AIBadge(
                      label: 'Your choice', icon: Icons.push_pin_outlined),
                  IconButton(
                    tooltip: slot.mealName == 'Snack'
                        ? 'Remove this snack'
                        : 'Let the planner choose this meal',
                    icon: Icon(Icons.close_rounded, size: 18, color: c.muted),
                    onPressed: () => context
                        .read<BBAppState>()
                        .removePick(day, slot.mealName),
                  ),
                ]),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text('\$${slot.cost.toStringAsFixed(2)}',
            style: BBText.bodyStrong.copyWith(color: c.ink)),
      ]),
    );
    return switch (slot) {
      DormMeal(:final recipe) => InkWell(
          borderRadius: BorderRadius.circular(BBTokens.r12),
          onTap: () => context.read<AppNav>().openRecipe(recipe.id),
          child: row,
        ),
      CampusMeal() => row,
    };
  }
}
