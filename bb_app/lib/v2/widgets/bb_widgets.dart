import 'package:flutter/material.dart';

import '../theme/bb_theme.dart';
import 'data_kind.dart';

export 'data_kind.dart';
import 'motion.dart';

/// A flat card with a hairline border. With [onTap] it becomes a button that
/// works with a mouse, a finger, a keyboard and a screen reader.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(BBTokens.s16),
    this.radius = BBTokens.r16,
    this.onTap,
    this.color,
    this.borderColor,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          if (elevated)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Material(
        color: color ?? c.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(color: borderColor ?? c.divider),
        ),
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : Semantics(
                button: true,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(padding: padding, child: child),
                ),
              ),
      ),
    );
  }
}

/// A small flat label, such as "High protein".
class AIBadge extends StatelessWidget {
  const AIBadge({
    super.key,
    required this.label,
    required this.icon,
    this.tone = BadgeTone.neutral,
  });

  final String label;
  final IconData icon;
  final BadgeTone tone;

  factory AIBadge.bestValue() => const AIBadge(
        label: 'Best value',
        icon: Icons.savings_outlined,
        tone: BadgeTone.good,
      );

  factory AIBadge.highProtein() => const AIBadge(
        label: 'High protein',
        icon: Icons.fitness_center_rounded,
      );

  factory AIBadge.cheapestNearby() => const AIBadge(
        label: 'Low price',
        icon: Icons.sell_outlined,
        tone: BadgeTone.good,
      );

  factory AIBadge.bulkDeal() => const AIBadge(
        label: 'Combo',
        icon: Icons.inventory_2_outlined,
      );

  @override
  Widget build(BuildContext context) {
    final color = tone.of(BBColors.of(context));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(BBTokens.r8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BBText.overline.copyWith(color: color)),
        ),
      ]),
    );
  }
}

enum BadgeTone {
  neutral,
  good,
  warn,
  ai,
  satellite;

  Color of(BBColors c) => switch (this) {
        BadgeTone.neutral => c.muted,
        BadgeTone.good => c.good,
        BadgeTone.warn => c.warn,
        BadgeTone.ai => c.ai,
        BadgeTone.satellite => c.satellite,
      };
}

extension DataKindStyle on DataKind {
  IconData get icon => switch (this) {
        DataKind.observed => Icons.sensors_rounded,
        DataKind.forecast => Icons.schedule_rounded,
        DataKind.historical => Icons.history_rounded,
        DataKind.estimated => Icons.calculate_outlined,
        DataKind.cached => Icons.save_outlined,
        DataKind.unavailable => Icons.cloud_off_rounded,
        DataKind.demo => Icons.science_outlined,
      };

  BadgeTone get tone => switch (this) {
        DataKind.observed => BadgeTone.good,
        DataKind.estimated ||
        DataKind.unavailable ||
        DataKind.demo =>
          BadgeTone.warn,
        _ => BadgeTone.neutral,
      };
}

class DataTag extends StatelessWidget {
  const DataTag(this.kind, {super.key, this.label});

  final DataKind kind;
  final String? label;

  @override
  Widget build(BuildContext context) =>
      AIBadge(label: label ?? kind.label, icon: kind.icon, tone: kind.tone);
}

/// The search box used on every screen that has one.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.controller,
    this.onChanged,
    this.onSubmitted,
  });

  final String hint;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: BBText.body.copyWith(color: c.ink),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(Icons.search_rounded, color: c.muted),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                ),
        ),
      ),
    );
  }
}

/// Filters that wrap on wide screens and scroll sideways on phones.
class FilterRow extends StatelessWidget {
  const FilterRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= BBBreakpoints.wide
          ? Wrap(spacing: 8, runSpacing: 8, children: children)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(spacing: 8, children: [
                for (final child in children)
                  // Without a limit, a chip keeps the width its label had
                  // before the font loaded, and cuts the text off.
                  ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: child),
              ]),
            );
}

/// The page title, with one line that says what the page is for.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, this.subtitle, {super.key, this.trailing});

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: BBTokens.s20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: BBText.h1.copyWith(color: c.ink)),
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: BBText.body.copyWith(color: c.muted)),
            ],
          ),
        ),
        if (trailing case final widget?) widget,
      ]),
    );
  }
}

/// A sheet on phones, a dialog on wide screens.
Future<T?> showPanel<T>(BuildContext context, WidgetBuilder builder,
    {double width = 560}) {
  if (MediaQuery.sizeOf(context).width >= BBBreakpoints.wide) {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: BBColors.of(context).bg,
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: builder(context),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: BBColors.of(context).bg,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: builder(context),
    ),
  );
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
                label,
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
                color: deltaPositive ? c.good : c.link,
              ),
              const SizedBox(width: 2),
              Text(
                delta!,
                style: BBText.caption.copyWith(
                  color: deltaPositive ? c.good : c.link,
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

/// The main action on a screen.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.fullWidth = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final button = icon == null
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 20),
            label: Text(label),
          );
    return fullWidth
        ? SizedBox(width: double.infinity, height: 52, child: button)
        : button;
  }
}

/// A row of choices where one is always selected.
class SegmentedSelector<T extends Object> extends StatelessWidget {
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
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.ink,
          selectedBackgroundColor: c.brand,
          selectedForegroundColor: Colors.white,
          side: BorderSide(color: c.divider),
          minimumSize: const Size(44, 48),
          textStyle: BBText.bodyStrong,
        ),
        segments: [
          for (final option in options)
            ButtonSegment(
              value: option,
              label: Text(labelBuilder(option),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        selected: {selected},
        onSelectionChanged: (chosen) => onChanged(chosen.single),
      ),
    );
  }
}
