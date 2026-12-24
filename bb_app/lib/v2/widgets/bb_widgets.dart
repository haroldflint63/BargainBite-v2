import 'package:flutter/material.dart';

import '../theme/bb_theme.dart';
import 'motion.dart';

/// Clean flat card — solid surface, hairline border, soft shadow.
/// No blur (faster + steadier on web).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(BBTokens.s16),
    this.radius = BBTokens.r20,
    this.onTap,
    this.gradient,
    this.borderColor,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = gradient == null ? c.surface : null;
    final border = borderColor ?? c.divider;

    Widget content = AnimatedContainer(
      duration: BBTokens.fast,
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: 1),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: child,
    );

    if (onTap != null) {
      content = _Tappable(onTap: onTap!, radius: radius, child: content);
    }
    return content;
  }
}

class _Tappable extends StatefulWidget {
  const _Tappable(
      {required this.child, required this.onTap, required this.radius});
  final Widget child;
  final VoidCallback onTap;
  final double radius;
  @override
  State<_Tappable> createState() => _TappableState();
}

class _TappableState extends State<_Tappable> {
  bool _down = false;
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.98 : (_hover ? 1.012 : 1),
          duration: BBTokens.fast,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// AI-flavoured pill badge — used for "Best Value", "High Protein", etc.
class AIBadge extends StatelessWidget {
  const AIBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.colors,
    this.dense = false,
  });

  final String label;
  final IconData icon;
  final List<Color> colors;
  final bool dense;

  factory AIBadge.bestValue() => const AIBadge(
        label: 'Best Value',
        icon: Icons.workspace_premium_rounded,
        colors: [BBTokens.aiPurple, BBTokens.aiCyan],
      );

  factory AIBadge.highProtein() => const AIBadge(
        label: 'High Protein',
        icon: Icons.fitness_center_rounded,
        colors: [Color(0xFF22C55E), Color(0xFF15803D)],
      );

  factory AIBadge.cheapestNearby() => const AIBadge(
        label: 'Cheapest Nearby',
        icon: Icons.bolt_rounded,
        colors: [BBTokens.csunRed, Color(0xFFFB923C)],
      );

  factory AIBadge.bulkDeal() => const AIBadge(
        label: 'Bulk Deal',
        icon: Icons.inventory_2_rounded,
        colors: [Color(0xFF0EA5E9), Color(0xFF1D4ED8)],
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: dense ? 8 : 10, vertical: dense ? 4 : 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: dense ? 11 : 13, color: Colors.white),
          SizedBox(width: dense ? 4 : 6),
          Flexible(
              child: Text(label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: dense ? 10.5 : 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

/// Stat tile: small label + large numeric value + optional delta.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.delta,
    this.deltaPositive = true,
    this.color,
  });
  final String label;
  final String value;
  final IconData? icon;
  final String? delta;
  final bool deltaPositive;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final accent = color ?? c.brand;
    return GlassCard(
      padding: const EdgeInsets.all(BBTokens.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BBText.overline.copyWith(color: c.muted),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BBText.h2.copyWith(color: c.ink, fontSize: 22),
          ),
          if (delta != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              Icon(
                deltaPositive
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 12,
                color: deltaPositive ? BBTokens.successGreen : BBTokens.csunRed,
              ),
              const SizedBox(width: 2),
              Text(
                delta!,
                style: BBText.caption.copyWith(
                  color:
                      deltaPositive ? BBTokens.successGreen : BBTokens.csunRed,
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

/// Section header with optional CTA.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          BBTokens.s4, BBTokens.s8, BBTokens.s4, BBTokens.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: BBText.h2.copyWith(color: c.ink)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: BBText.body.copyWith(color: c.muted)),
                ],
              ],
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: c.brand),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(actionLabel!,
                      style: BBText.bodyStrong.copyWith(color: c.brand)),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Animated shimmer skeleton block.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.radius = 8,
  });
  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void initState() {
    super.initState();
    loopMotion(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * t, 0),
              end: Alignment(1 + 2 * t, 0),
              colors: isDark
                  ? const [
                      Color(0xFF1C1D24),
                      Color(0xFF272830),
                      Color(0xFF1C1D24),
                    ]
                  : const [
                      Color(0xFFEDEDE6),
                      Color(0xFFF7F5F0),
                      Color(0xFFEDEDE6),
                    ],
            ),
          ),
        );
      },
    );
  }
}

/// Friendly empty state.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(BBTokens.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.brand.withValues(alpha: 0.1),
              ),
              child: Icon(icon, size: 32, color: c.brand),
            ),
            const SizedBox(height: BBTokens.s20),
            Text(title,
                textAlign: TextAlign.center,
                style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: BBText.body.copyWith(color: c.muted)),
            if (actionLabel != null) ...[
              const SizedBox(height: BBTokens.s20),
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: c.brand,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Friendly error state.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(BBTokens.s16),
      borderColor: BBTokens.csunRed.withValues(alpha: 0.4),
      child: Row(children: [
        const Icon(Icons.error_outline_rounded, color: BBTokens.csunRed),
        const SizedBox(width: 12),
        Expanded(
          child: Text(message, style: BBText.body),
        ),
        if (onRetry != null)
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
      ]),
    );
  }
}

/// Big CTA button with gradient.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.colors = const [BBTokens.csunRed, BBTokens.csunRedDeep],
    this.fullWidth = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final List<Color> colors;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final btn = AnimatedOpacity(
      opacity: disabled ? 0.5 : 1,
      duration: BBTokens.fast,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(
                    child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: 0.2,
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

/// Segmented selector (e.g. budget tiers).
class SegmentedSelector<T> extends StatelessWidget {
  const SegmentedSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.labelBuilder,
  });
  final List<T> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T) labelBuilder;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(BBTokens.r16),
        border: Border.all(color: c.divider),
      ),
      child: Row(
        children: options.map((o) {
          final active = o == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(o),
              child: AnimatedContainer(
                duration: BBTokens.fast,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: active ? c.brand : Colors.transparent,
                  borderRadius: BorderRadius.circular(BBTokens.r12),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: c.brand.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    labelBuilder(o),
                    style: BBText.bodyStrong.copyWith(
                      color: active ? Colors.white : c.ink,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
