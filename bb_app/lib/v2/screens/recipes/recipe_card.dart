import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../nav.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/read_together.dart';
import '../../widgets/responsive_grid.dart';
import '../../widgets/recipe_image.dart';

class RecipeSkeleton extends StatelessWidget {
  const RecipeSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(height: 140, radius: BBTokens.r12),
            SizedBox(height: 12),
            SkeletonBox(width: 180, height: 16),
            SizedBox(height: 8),
            SkeletonBox(width: 120, height: 12),
          ],
        ),
      );
}

class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    this.note,
  });

  final Recipe recipe;
  final VoidCallback onTap;

  /// One line under the facts, such as what the pantry is missing.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final cost = recipe.estimatedCost;
    final protein = recipe.proteinGrams;
    final card = GlassCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(aspectRatio: 16 / 9, child: RecipeImage(recipe)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(recipe.name, style: BBText.h3.copyWith(color: c.ink)),
                const SizedBox(height: 6),
                Text(
                  [
                    if (cost != null) 'About \$${cost.toStringAsFixed(2)}',
                    recipeTime(recipe),
                    if (protein != null) '$protein g protein',
                  ].join(' · '),
                  style: BBText.caption.copyWith(color: c.muted),
                ),
                if (note case final text?) ...[
                  const SizedBox(height: 6),
                  Text(text, style: BBText.caption.copyWith(color: c.ink)),
                ],
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  EquipmentBadge(recipe),
                  if (recipe.videoUrl != null)
                    const AIBadge(
                        label: 'Video', icon: Icons.play_circle_outline),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
    // The button lies over the photo, but is read after the recipe.
    return ReadTogether(
      child: Stack(children: [
        Semantics(sortKey: const OrdinalSortKey(0), child: card),
        Positioned(
          right: 8,
          top: 8,
          child: Semantics(
              sortKey: const OrdinalSortKey(1), child: FavoriteButton(recipe)),
        ),
      ]),
    );
  }
}

/// Recipe cards that open their recipe.
class RecipeGrid extends StatelessWidget {
  const RecipeGrid(this.recipes, {super.key, this.minColumnWidth = 340});

  final Iterable<Recipe> recipes;
  final double minColumnWidth;

  @override
  Widget build(BuildContext context) => ResponsiveGrid(
        gap: 16,
        minColumnWidth: minColumnWidth,
        children: [
          for (final r in recipes)
            RecipeCard(
              key: ValueKey(r.id),
              recipe: r,
              onTap: () => context.read<AppNav>().openRecipe(r.id),
            ),
        ],
      );
}

/// The simplest kitchen the recipe works in.
class EquipmentBadge extends StatelessWidget {
  const EquipmentBadge(this.recipe, {super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final category = recipe.category;
    return AIBadge(
      label: category.label,
      icon: category == EquipmentCategory.unknown
          ? Icons.help_outline_rounded
          : category.dorm
              ? Icons.bed_outlined
              : Icons.countertops_outlined,
      tone: category == EquipmentCategory.unknown
          ? BadgeTone.warn
          : category.dorm
              ? BadgeTone.good
              : BadgeTone.neutral,
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.recipe, {super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final saved = context
        .select<BBAppState, bool>((s) => s.favorites.contains(recipe.id));
    return IconButton(
      tooltip: saved
          ? 'Remove ${recipe.name} from saved recipes'
          : 'Save ${recipe.name}',
      style: IconButton.styleFrom(
        backgroundColor: c.surface,
        foregroundColor: saved ? c.link : c.ink,
        side: BorderSide(color: c.divider),
      ),
      icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          size: 20),
      onPressed: () => context.read<BBAppState>().toggleFavorite(recipe.id),
    );
  }
}
