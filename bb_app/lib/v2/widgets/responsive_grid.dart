import 'package:flutter/material.dart';

import 'motion.dart';
import 'read_together.dart';

/// Lays cards out in as many columns as fit: one on a phone, more on a desktop.
/// Cards that have a key glide to their new place when the order changes.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minColumnWidth = 340,
    this.gap = 12,
  });

  final List<Widget> children;
  final double minColumnWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    // Larger text needs wider columns.
    final minWidth = MediaQuery.textScalerOf(context).scale(minColumnWidth);
    return LayoutBuilder(builder: (context, constraints) {
      final columns = ((constraints.maxWidth + gap) / (minWidth + gap)).floor();
      if (columns <= 1) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [
            for (final child in children)
              GlideOnMove(key: child.key, child: child),
          ],
        );
      }
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children)
            // Rounded down so rounding error cannot push a card to a new row.
            GlideOnMove(
              key: child.key,
              child: SizedBox(
                  width: width.floorToDouble(),
                  child: ReadTogether(child: child)),
            ),
        ],
      );
    });
  }
}
