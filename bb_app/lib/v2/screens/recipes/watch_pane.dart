import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/recipe.dart';
import '../../data/recipe_search.dart';
import '../../data/recipes.dart';
import '../../nav.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/responsive_grid.dart';
import 'recipe_card.dart';
import 'recipe_image.dart';
import 'recipe_video.dart';

/// Recipes with a cooking video. Choosing one opens the video with its steps.
class WatchPane extends StatefulWidget {
  const WatchPane({super.key});

  @override
  State<WatchPane> createState() => _WatchPaneState();
}

class _WatchPaneState extends State<WatchPane> {
  static const _pageSize = 12;

  var _query = const RecipeQuery();
  bool _savedOnly = false;
  int _shown = _pageSize;

  void _change(VoidCallback change) => setState(() {
        change();
        _shown = _pageSize;
      });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    final c = BBColors.of(context);
    final recipes = [
      for (final r in SampleRecipes.all)
        if (r.videoId != null &&
            _query.allowsFacts(r, state.rules) &&
            (!_savedOnly || state.favorites.contains(r.id)))
          r,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Each video shows the same kind of dish made with the same '
          'appliance. Amounts can differ, so follow the ones written here.',
          style: BBText.body.copyWith(color: c.muted),
        ),
        const SizedBox(height: 16),
        FilterRow(children: [
          for (final kitchen in KitchenFilter.values)
            ChoiceChip(
              label: Text(kitchen.label),
              selected: _query.kitchen == kitchen,
              onSelected: (_) =>
                  _change(() => _query = _query.copyWith(kitchen: kitchen)),
            ),
          FilterChip(
            label: const Text('Fits my profile'),
            selected: _query.fitsMe,
            onSelected: (on) =>
                _change(() => _query = _query.copyWith(fitsMe: on)),
          ),
          FilterChip(
            label: const Text('Saved'),
            selected: _savedOnly,
            onSelected: (on) => _change(() => _savedOnly = on),
          ),
        ]),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
              '${recipes.length} ${recipes.length == 1 ? 'video' : 'videos'}',
              style: BBText.bodyStrong.copyWith(color: c.ink)),
        ),
        const SizedBox(height: 12),
        if (recipes.isEmpty)
          const EmptyState(
            icon: Icons.videocam_off_outlined,
            title: 'No video matches',
            message: 'Remove a filter to see more.',
          ),
        ResponsiveGrid(gap: 16, children: [
          for (final r in recipes.take(_shown))
            _VideoCard(r, key: ValueKey(r.id)),
        ]),
        if (recipes.length > _shown) ...[
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton(
              onPressed: () => setState(() => _shown += _pageSize),
              child: Text('Show ${recipes.length - _shown} more'),
            ),
          ),
        ],
      ],
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard(this.recipe, {super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Stack(children: [
      GlassCard(
        onTap: () => context.read<AppNav>().cook(recipe.id),
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(aspectRatio: 16 / 9, child: VideoPoster(recipe)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(recipe.name, style: BBText.h3.copyWith(color: c.ink)),
                  const SizedBox(height: 6),
                  Text('“${recipe.videoTitle}” by ${recipe.videoCreator}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: BBText.caption.copyWith(color: c.muted)),
                  const SizedBox(height: 6),
                  Text(
                    'About \$${recipe.estimatedCost!.toStringAsFixed(2)} · '
                    '${recipeTime(recipe)}',
                    style: BBText.caption.copyWith(color: c.ink),
                  ),
                  const SizedBox(height: 10),
                  EquipmentBadge(recipe),
                ],
              ),
            ),
          ],
        ),
      ),
      Positioned(right: 8, top: 8, child: FavoriteButton(recipe)),
    ]);
  }
}
