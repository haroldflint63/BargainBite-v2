import 'dart:math';

import 'package:flutter/material.dart';

import '../data/money.dart';
import '../theme/bb_theme.dart';

/// Named amounts, each with its value and a bar on a shared scale from zero.
class AmountBars extends StatelessWidget {
  const AmountBars(this.rows, {super.key});

  final List<({String label, String? note, int cents})> rows;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final highest = rows.map((r) => r.cents).fold(1, max);
    return Column(children: [
      for (final row in rows)
        MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(row.label,
                        style: BBText.body.copyWith(color: c.ink)),
                  ),
                  if (row.note case final note?)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(note,
                          style: BBText.caption.copyWith(color: c.muted)),
                    ),
                  Text(formatCents(row.cents),
                      style: BBText.bodyStrong.copyWith(color: c.ink)),
                ]),
                const SizedBox(height: 6),
                FractionallySizedBox(
                  widthFactor: max(row.cents / highest, 0.01),
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: c.brand,
                      borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(4)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ]);
  }
}
