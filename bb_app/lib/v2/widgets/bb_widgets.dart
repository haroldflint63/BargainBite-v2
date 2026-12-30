import 'package:flutter/material.dart';

import '../theme/bb_theme.dart';
import 'data_kind.dart';

export 'data_kind.dart';
import 'motion.dart';

/// A heading, as its own part of the page for screen readers. A page has one of
/// [level] 1. Panels are named by their first heading.
class Heading extends StatelessWidget {
  const Heading(
    this.text, {
    super.key,
    this.level = 2,
    this.style = BBText.h2,
    this.liveRegion = false,
    this.textAlign,
  });

  /// The title of a page.
  const Heading.page(this.text, {super.key})
      : level = 1,
        style = BBText.h1,
        liveRegion = false,
        textAlign = null;

  final String text;
  final int level;
  final TextStyle style;

  /// Reads the heading out when it appears or changes.
  final bool liveRegion;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        header: true,
        headingLevel: level,
        liveRegion: liveRegion ? true : null,
        child: Text(text,
            textAlign: textAlign,
            textScaler:
                style.fontSize! > 20 ? BBText.largeScaler(context) : null,
            style: style.copyWith(color: BBColors.of(context).ink)),
      );
}

/// Text to select and copy. [SelectableText] alone reaches a screen reader as a
/// disabled text field without a name.
class CopyText extends StatelessWidget {
  const CopyText(this.text,
      {super.key, required this.style, this.liveRegion = false});

  final String text;
  final TextStyle style;

  /// Reads the text out when it appears.
  final bool liveRegion;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: text,
        liveRegion: liveRegion ? true : null,
        excludeSemantics: true,
        child: SelectableText(text, style: style),
      );
}

/// The scrolling column of a page. A plain [ListView] runs the texts of a
/// child together and reads them before its buttons. Here a screen reader
/// meets everything one by one, in the order it is shown.
class PageList extends StatelessWidget {
  const PageList({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 48),
    this.controller,
  });

  final List<Widget> children;
  final EdgeInsets padding;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => ListView(
        controller: controller,
        padding: padding,
        children: [
          for (final child in children)
            Semantics(explicitChildNodes: true, child: child),
        ],
      );
}

/// A panel's name, with a way out for everyone who cannot press Escape or tap
/// beside the panel.
class PanelTitle extends StatelessWidget {
  const PanelTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Heading(title),
            ),
          ),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.maybePop(context),
          ),
        ],
      );
}

/// What a panel shows: its [title], then [children], scrolling when they do
/// not fit.
class PanelBody extends StatelessWidget {
  const PanelBody({
    super.key,
    required this.title,
    required this.children,
    this.stretch = false,
  });

  final String title;
  final List<Widget> children;

  /// Makes each child as wide as the panel.
  final bool stretch;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Semantics(
            explicitChildNodes: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: stretch
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.start,
              children: [PanelTitle(title), ...children],
            ),
          ),
        ),
      );
}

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
          hintMaxLines: 3,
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
  Widget build(BuildContext context) => BBBreakpoints.isWide(context)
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
      child: _BesideOrBelow(
        action: trailing,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading.page(title),
            const SizedBox(height: 4),
            Text(subtitle, style: BBText.body.copyWith(color: c.muted)),
          ],
        ),
      ),
    );
  }
}

/// An [action] at the end of the line, or below [child] when the text is large.
class _BesideOrBelow extends StatelessWidget {
  const _BesideOrBelow({
    required this.child,
    required this.action,
    this.align = CrossAxisAlignment.start,
  });

  final Widget child;
  final Widget? action;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => switch (action) {
        null => child,
        final action when BBBreakpoints.isLargeText(context) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [child, action]),
        final action => Row(
            crossAxisAlignment: align,
            children: [Expanded(child: child), action]),
      };
}

/// A sheet on phones, a dialog on wide screens.
Future<T?> showPanel<T>(BuildContext context, WidgetBuilder builder,
    {double width = 560}) {
  if (BBBreakpoints.isWide(context)) {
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
    useSafeArea: true,
    backgroundColor: BBColors.of(context).bg,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Flutter's own handle is a button for screen readers. It takes the
        // focus from the panel's title and does not show it.
        Container(
          width: 32,
          height: 4,
          margin: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: BBColors.of(context).outline,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Flexible(child: builder(context)),
      ]),
    ),
  );
}

/// One figure with its name.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: BBText.overline.copyWith(color: c.muted)),
            const SizedBox(height: 10),
            Text(value, style: BBText.h2.copyWith(color: c.ink)),
          ],
        ),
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
      padding: const EdgeInsets.only(top: BBTokens.s8, bottom: BBTokens.s12),
      child: _BesideOrBelow(
        align: CrossAxisAlignment.end,
        action: actionLabel == null
            ? null
            : TextButton(
                onPressed: onAction,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(actionLabel!, semanticsLabel: '$actionLabel: $title'),
                    const Icon(Icons.arrow_forward_rounded, size: 16),
                  ],
                ),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading(title),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: BBText.body.copyWith(color: c.muted)),
            ],
          ],
        ),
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
                color: c.link.withValues(alpha: 0.1),
              ),
              child: Icon(icon, size: 32, color: c.link),
            ),
            const SizedBox(height: BBTokens.s20),
            Heading(title, textAlign: TextAlign.center),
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

/// What is wrong in a form. A screen reader says it when it appears.
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = BBColors.of(context).link;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.error_outline_rounded, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
            child: Text(message, style: BBText.body.copyWith(color: color))),
      ]),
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
          child: Semantics(
            liveRegion: true,
            child: Text(message, style: BBText.body),
          ),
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
        direction: BBBreakpoints.isLargeText(context)
            ? Axis.vertical
            : Axis.horizontal,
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
              label: Text(labelBuilder(option), textAlign: TextAlign.center),
            ),
        ],
        selected: {selected},
        onSelectionChanged: (chosen) => onChanged(chosen.single),
      ),
    );
  }
}
