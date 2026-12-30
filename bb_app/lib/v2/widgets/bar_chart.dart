import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/bb_theme.dart';
import 'bb_widgets.dart';

typedef Bar = ({String label, double value});

/// Bars with one scale from zero, an optional limit line, and a tooltip on
/// each bar. Screen readers get the values as text.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.title,
    required this.bars,
    required this.format,
    this.limit,
    this.limitLabel,
    this.color,
    this.height = 140,
    this.labelEvery = 1,
  });

  final String title;
  final List<Bar> bars;
  final String Function(double value) format;
  final double? limit;
  final String? limitLabel;
  final Color? color;
  final double height;

  /// Shows every nth label when there are many bars.
  final int labelEvery;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final highest =
        [...bars.map((b) => b.value), (limit ?? 0) * 1.05, 0.001].reduce(max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(title, style: BBText.h3),
        const SizedBox(height: 4),
        Text(
          [
            'Highest ${format(bars.map((b) => b.value).fold(0, max))}',
            if (limit != null) '$limitLabel: ${format(limit!)}',
          ].join(' · '),
          style: BBText.caption.copyWith(color: c.muted),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: '$title. '
              '${bars.map((b) => '${b.label}: ${format(b.value)}').join(', ')}',
          child: ExcludeSemantics(
            child: Column(children: [
              SizedBox(
                height: height,
                child: Stack(children: [
                  Positioned.fill(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final bar in bars)
                          Expanded(
                            child: Tooltip(
                              message: '${bar.label}: ${format(bar.value)}',
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  widthFactor: 0.72,
                                  heightFactor: max(bar.value / highest, 0.004),
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 40),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: color ?? c.brand,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                                top: Radius.circular(4)),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (limit != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: height * limit! / highest,
                      child: Container(height: 1.5, color: c.ink),
                    ),
                ]),
              ),
              Container(height: 1, color: c.divider),
              const SizedBox(height: 6),
              Row(children: [
                for (final (i, bar) in bars.indexed)
                  Expanded(
                    child: Text(
                      i % labelEvery == 0 ? bar.label : '',
                      textAlign: TextAlign.center,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: BBText.overline.copyWith(color: c.muted),
                    ),
                  ),
              ]),
            ]),
          ),
        ),
      ],
    );
  }
}
