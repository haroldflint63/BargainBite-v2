import 'package:flutter/material.dart';

import '../theme/bb_theme.dart';

/// A photo of food from the web, and a plain tile while it loads or when there
/// is none. The browser keeps a copy of each photo. The name of the food is
/// always beside it, so it has no label of its own.
class WebPhoto extends StatelessWidget {
  const WebPhoto(this.url, {super.key});

  final String? url;

  /// What shows in place of a photo.
  static Widget tile(BuildContext context) {
    final c = BBColors.of(context);
    return ColoredBox(
      color: c.divider,
      child: Center(child: Icon(Icons.restaurant_rounded, color: c.muted)),
    );
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: switch (url) {
          final url? when url.isNotEmpty => Image.network(
              url,
              fit: BoxFit.cover,
              frameBuilder: (context, photo, frame, _) =>
                  frame == null ? tile(context) : photo,
              errorBuilder: (context, _, __) => tile(context),
            ),
          _ => tile(context),
        },
      );
}
