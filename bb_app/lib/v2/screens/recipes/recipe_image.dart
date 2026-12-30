import 'package:flutter/material.dart';

import '../../data/recipe.dart';
import '../../widgets/web_photo.dart';

/// The recipe's photo, or a plain tile when there is none or it cannot load.
class RecipeImage extends StatelessWidget {
  const RecipeImage(this.recipe, {super.key});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final src = recipe.imageUrl;
    if (!src.startsWith('assets/')) return WebPhoto(src);
    return Image.asset(
      src,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (context, _, __) => WebPhoto.tile(context),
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
