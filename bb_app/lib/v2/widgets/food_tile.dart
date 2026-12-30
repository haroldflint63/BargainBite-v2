import 'package:cached_network_image/cached_network_image.dart';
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
    final c = BBColors.of(context);
    final price = option.price;
    final walk = option
        .walkFrom(context.select<BBAppState, CampusBuilding>((s) => s.home));
    return GlassCard(
      onTap: () => _open(context),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: switch (option) {
              FoodOption(:final recipe?) => RecipeImage(recipe),
              _ => _DealImage(option.deal!.imageUrl),
            },
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(option.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BBText.caption.copyWith(color: c.muted),
                ),
                if (!option.cooked) ...[
                  const SizedBox(height: 8),
                  const DataTag(DataKind.demo),
                ],
                if (recommendation case final item?)
                  TextButton(
                    style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(48, 40)),
                    onPressed: () => WhyPanel.show(context, item),
                    child: const Text('Why recommended?'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DealImage extends StatelessWidget {
  const _DealImage(this.url);

  final String? url;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final tile = ColoredBox(
      color: c.divider,
      child: Center(child: Icon(Icons.restaurant_rounded, color: c.muted)),
    );
    return ExcludeSemantics(
      child: url == null
          ? tile
          : CachedNetworkImage(
              imageUrl: url!,
              fit: BoxFit.cover,
              placeholder: (_, __) => ColoredBox(color: c.divider),
              errorWidget: (_, __, ___) => tile,
            ),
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
