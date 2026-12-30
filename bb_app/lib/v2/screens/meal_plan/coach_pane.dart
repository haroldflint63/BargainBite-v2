import 'package:flutter/material.dart';

import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';

/// Weekly advice. [text] is null while the first answer is loading.
class CoachPane extends StatelessWidget {
  const CoachPane({
    super.key,
    required this.text,
    required this.isAi,
    required this.onRefresh,
  });

  final String? text;
  final bool isAi;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isAi)
            const AIBadge(
              label: 'Written by AI from your plan',
              icon: Icons.auto_awesome_outlined,
              tone: BadgeTone.ai,
            )
          else
            Text('Tips for this week', style: BBText.h3.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          if (text case final advice?)
            Text(advice,
                style: BBText.body.copyWith(color: c.ink, height: 1.55))
          else
            for (final width in const [280.0, 320.0, 240.0]) ...[
              SkeletonBox(width: width, height: 14),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Get new advice'),
          ),
        ],
      ),
    );
  }
}
