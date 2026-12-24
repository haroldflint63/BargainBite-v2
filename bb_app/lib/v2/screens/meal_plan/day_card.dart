import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/csun_data.dart';
import '../../data/models.dart';
import '../../planner/week_planner.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// One day of the week: its classes and the meals planned around them.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.dayLabel,
    required this.expanded,
    required this.onTap,
    required this.classes,
    required this.slots,
    required this.onRemoveClass,
  });

  final String dayLabel;
  final bool expanded;
  final VoidCallback onTap;
  final List<ClassBlock> classes;
  final List<MealSlot> slots;
  final void Function(String id) onRemoveClass;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final dayCost = slots.fold<double>(0, (total, m) => total + m.cost);
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.brand.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(dayLabel,
                  style: BBText.caption
                      .copyWith(color: c.brand, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    classes.isEmpty
                        ? 'No classes'
                        : classes.map((cl) => cl.label).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BBText.bodyStrong.copyWith(color: c.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${slots.length} meals planned',
                    style: BBText.caption.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text('\$${dayCost.toStringAsFixed(2)}',
                style: BBText.h3.copyWith(color: c.ink)),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: BBTokens.fast,
              child: Icon(Icons.expand_more_rounded, size: 20, color: c.muted),
            ),
          ]),
          AnimatedSize(
            duration: BBTokens.fast,
            curve: Curves.easeOutCubic,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (classes.isNotEmpty) ...[
                          Text('CLASSES',
                              style: BBText.caption.copyWith(
                                  color: c.muted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8)),
                          const SizedBox(height: 6),
                          for (final cl in classes) _classRow(c, cl),
                          const SizedBox(height: 10),
                        ],
                        Text('MEALS',
                            style: BBText.caption.copyWith(
                                color: c.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8)),
                        const SizedBox(height: 6),
                        if (slots.isEmpty)
                          Text('No meal-sized gaps today.',
                              style: BBText.caption.copyWith(color: c.muted))
                        else
                          for (final s in slots) _slotRow(c, s),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _classRow(BBColors c, ClassBlock cl) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Container(
          width: 56,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: c.divider,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text('${cl.startHour}–${cl.endHour}',
              style: BBText.caption.copyWith(
                  color: c.ink, fontSize: 10, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(cl.label,
                  style: BBText.body.copyWith(color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text(cl.location.label,
                  style: BBText.caption.copyWith(color: c.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        IconButton(
          icon: Icon(Icons.close_rounded, size: 16, color: c.muted),
          tooltip: 'Remove class',
          onPressed: () => onRemoveClass(cl.id),
        ),
      ]),
    );
  }

  Widget _slotRow(BBColors c, MealSlot s) {
    final (Widget thumbnail, String details) = switch (s) {
      DormMeal(:final recipe) => (
          CachedNetworkImage(
            imageUrl: recipe.imageUrl,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => Container(color: c.divider),
          ),
          'Cook · ${recipe.minutes} min · ${recipe.proteinGrams}g protein',
        ),
      CampusMeal(:final venue, :final walkMinutes) => (
          Container(
            color: venue.color.withValues(alpha: 0.18),
            child: Icon(Icons.restaurant_rounded, size: 18, color: venue.color),
          ),
          [
            venue.location.label,
            '${venue.minutesToServe} min visit',
            if (walkMinutes > 0) '$walkMinutes min walk',
            if (venue.acceptsDiningDollars) 'Matador \$',
          ].join(' · '),
        ),
    };
    final isDorm = s is DormMeal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 44,
            height: 44,
            child: thumbnail,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 38,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('${s.hour}:00',
                      style: BBText.caption.copyWith(
                          color: c.ink,
                          fontSize: 9,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 6),
                Text(s.mealName.toUpperCase(),
                    style: BBText.caption.copyWith(
                        color: c.muted,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 1)),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: isDorm
                        ? c.brand.withValues(alpha: 0.12)
                        : Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(isDorm ? 'DORM' : 'CAMPUS',
                      style: BBText.caption.copyWith(
                          color: isDorm ? c.brand : Colors.orange.shade800,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8)),
                ),
              ]),
              const SizedBox(height: 2),
              Text(s.title,
                  style: BBText.body.copyWith(color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              Text(
                details,
                style: BBText.caption.copyWith(color: c.muted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (s.nextClass case final next?)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Next: ${next.label} in ${s.minutesToNextClass} min',
                    style: BBText.caption.copyWith(
                        color: c.brand,
                        fontSize: 10,
                        fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
        Text('\$${s.cost.toStringAsFixed(2)}',
            style: BBText.bodyStrong.copyWith(color: c.ink)),
      ]),
    );
  }
}
