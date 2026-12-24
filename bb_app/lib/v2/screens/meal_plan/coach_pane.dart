import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF7B61FF).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.auto_awesome_rounded,
                    size: 12, color: Color(0xFF7B61FF)),
                const SizedBox(width: 4),
                Text(isAi ? 'AI COACH' : 'COACH',
                    style: BBText.caption.copyWith(
                        color: const Color(0xFF7B61FF),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          if (text == null)
            Column(children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: c.divider,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )
                      .animate(onPlay: (c) => c.repeat())
                      .shimmer(duration: 1200.ms),
                ),
            ])
          else
            Text(text!,
                style: BBText.body.copyWith(color: c.ink, height: 1.55)),
          const SizedBox(height: 16),
          _toolBtn(c, Icons.refresh_rounded, 'Refresh advice', onRefresh),
        ],
      ),
    );
  }

  Widget _toolBtn(
      BBColors c, IconData icon, String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.divider),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: c.brand),
            const SizedBox(width: 6),
            Text(label,
                style: BBText.caption
                    .copyWith(color: c.ink, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
