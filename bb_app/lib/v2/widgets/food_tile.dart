import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../nav.dart';
import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../recommend/food_option.dart';
import '../recommend/recommender.dart';
import '../recommend/why_panel.dart';
import '../screens/recipes/recipe_image.dart';
import '../theme/bb_theme.dart';
import 'bb_widgets.dart';
import 'deal_card.dart';
import 'web_photo.dart';

/// A photo card for a recipe or a menu item.
class FoodTile extends StatelessWidget {
  const FoodTile(this.option, {super.key, this.recommendation});

  final FoodOption option;

  /// Adds "Why this?" when the card is a suggestion.
  final Recommendation? recommendation;

  static const width = 248.0;

  void _open(BuildContext context) => switch (option.recipe) {
        final recipe? => context.read<AppNav>().openRecipe(recipe.id),
        null => DealSheet.show(context, option.deal!),
      };

  @override
  Widget build(BuildContext context) {
    final about = _about(context);
    final item = recommendation;
    if (item == null) {
      return GlassCard(
          onTap: () => _open(context), padding: EdgeInsets.zero, child: about);
    }
    // Two buttons, one below the other. Screen readers cannot reach a button
    // that is inside a button.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: GlassCard(
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              button: true,
              child: InkWell(onTap: () => _open(context), child: about),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => WhyPanel.show(context, item),
                child: Text('Why recommended?',
                    semanticsLabel: 'Why recommended? ${option.name}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _about(BuildContext context) {
    final c = BBColors.of(context);
    final price = option.price;
    final walk = option
        .walkFrom(context.select<BBAppState, CampusBuilding>((s) => s.home));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: switch (option) {
            FoodOption(:final recipe?) => RecipeImage(recipe),
            _ => WebPhoto(option.deal!.imageUrl),
          },
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(option.name,
                  style: BBText.bodyStrong.copyWith(color: c.ink)),
              const SizedBox(height: 4),
              Text(
                [
                  if (price != null)
                    '${option.cooked ? 'About ' : ''}\$${price.toStringAsFixed(2)}',
                  if (option.cooked && option.minutes != null)
                    '${option.minutes} min'
                  else if (!option.cooked)
                    '$walk min walk',
                ].join(' · '),
                style: BBText.caption.copyWith(color: c.ink),
              ),
              const SizedBox(height: 2),
              Text(
                option.cooked ? 'Make it yourself' : option.deal!.store.name,
                style: BBText.caption.copyWith(color: c.muted),
              ),
              if (!option.cooked) ...[
                const SizedBox(height: 8),
                const DataTag(DataKind.demo),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A titled row of cards that scrolls sideways.
class FoodRow extends StatelessWidget {
  const FoodRow({
    super.key,
    required this.title,
    required this.tiles,
    this.note,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? note;
  final List<FoodTile> tiles;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            subtitle: note,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            // Cards in a row share one height.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  for (final tile in tiles)
                    SizedBox(width: FoodTile.width, child: tile),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
