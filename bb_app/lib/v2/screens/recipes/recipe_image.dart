import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/recipe.dart';
import '../../theme/bb_theme.dart';

/// The recipe's photo, or a plain tile when there is none or it cannot load.
class RecipeImage extends StatelessWidget {
  const RecipeImage(this.recipe, {super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final src = recipe.imageUrl;
    final c = BBColors.of(context);
    final tile = ColoredBox(
      color: c.divider,
      child: Center(
        child: Icon(Icons.restaurant_rounded, size: 32, color: c.muted),
      ),
    );
    // The recipe name is always beside the photo, so it needs no label.
    return ExcludeSemantics(
      child: src.isEmpty
          ? tile
          : src.startsWith('assets/')
              ? Image.asset(src,
                  fit: BoxFit.cover, errorBuilder: (_, __, ___) => tile)
              : CachedNetworkImage(
                  imageUrl: src,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => ColoredBox(color: c.divider),
                  errorWidget: (_, __, ___) => tile,
                  fadeInDuration: BBTokens.fast,
                ),
    );
  }
}

/// "5 min", or "5 min + 6 h wait" when the food rests or chills.
String recipeTime(Recipe r) {
  final minutes = r.minutes;
  if (minutes == null) return 'Time not listed';
  final wait = r.passiveMinutes ?? 0;
  return [
    '$minutes min',
    if (wait >= 60) '${wait ~/ 60} h wait' else if (wait > 0) '$wait min wait',
  ].join(' + ');
}
