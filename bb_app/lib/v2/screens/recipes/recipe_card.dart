import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../data/models.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/motion.dart';

class RecipeSkeleton extends StatelessWidget {
  const RecipeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        height: 220,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.divider),
        ),
      ).animate(onPlay: loopMotion).shimmer(
            duration: 1400.ms,
            color: Colors.white.withValues(alpha: 0.06),
          ),
    );
  }
}

class RecipeCard extends StatelessWidget {
  const RecipeCard({super.key, required this.recipe, required this.onTap});
  final Recipe recipe;
  String get _about => recipe.isEstimated ? '~' : '';
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Hero(
                tag: 'recipe-${recipe.id}',
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: recipe.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: c.divider),
                      errorWidget: (_, __, ___) => Container(
                        color: c.divider,
                        alignment: Alignment.center,
                        child: const Icon(Icons.restaurant_rounded, size: 32),
                      ),
                      fadeInDuration: const Duration(milliseconds: 220),
                    ),
                    if (recipe.videoUrl != null)
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red.shade700,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.play_arrow_rounded,
                                size: 14, color: Colors.white),
                            const SizedBox(width: 2),
                            Text('Video',
                                style: BBText.caption.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11)),
                          ]),
                        ),
                      ),
                    if (recipe.dormFriendly)
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: c.brand,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.home_work_rounded,
                                size: 12, color: Colors.white),
                            const SizedBox(width: 4),
                            Text('Dorm OK',
                                style: BBText.caption.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11)),
                          ]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(recipe.name, style: BBText.h3.copyWith(color: c.ink)),
                const SizedBox(height: 8),
                Row(children: [
                  _metric(c, Icons.schedule_rounded,
                      '$_about${recipe.minutes} min'),
                  const SizedBox(width: 12),
                  _metric(c, Icons.attach_money_rounded,
                      '$_about\$${recipe.estimatedCost.toStringAsFixed(2)}'),
                  const SizedBox(width: 12),
                  _metric(c, Icons.fitness_center_rounded,
                      '$_about${recipe.proteinGrams}g'),
                ]),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in recipe.tags.take(3))
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: c.brand.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(t,
                            style: BBText.caption.copyWith(
                                color: c.brand,
                                fontWeight: FontWeight.w700,
                                fontSize: 11)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(BBColors c, IconData icon, String text) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: c.muted),
      const SizedBox(width: 4),
      Text(text, style: BBText.caption.copyWith(color: c.muted)),
    ]);
  }
}
