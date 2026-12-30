import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/sample_data.dart';
import '../theme/bb_theme.dart';
import 'bb_widgets.dart';
import 'web_photo.dart';

/// One menu item as a list row.
class DealCard extends StatelessWidget {
  const DealCard({super.key, required this.deal, this.onTap});

  final Deal deal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final saving = deal.savingsPct;
    // Large text needs the room that the photo takes.
    final large = BBBreakpoints.isLargeText(context);
    final price = Text('\$${deal.price.toStringAsFixed(2)}',
        style: BBText.h3.copyWith(color: c.ink));
    final off = saving == null
        ? null
        : Text('${saving.toStringAsFixed(0)}% off',
            style: BBText.caption.copyWith(color: c.good));
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        if (!large) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(BBTokens.r12),
            child:
                SizedBox.square(dimension: 72, child: WebPhoto(deal.imageUrl)),
          ),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(deal.name, style: BBText.bodyStrong.copyWith(color: c.ink)),
              const SizedBox(height: 2),
              Text(deal.store.name,
                  style: BBText.caption.copyWith(color: c.muted)),
              Text('${deal.proteinGrams} g protein · ${deal.calories} calories',
                  style: BBText.caption.copyWith(color: c.muted)),
              if (large) ...[price, if (off != null) off],
            ],
          ),
        ),
        if (!large) ...[
          const SizedBox(width: 10),
          Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [price, if (off != null) off]),
        ],
      ]),
    );
  }
}

/// The details of one menu item.
class DealSheet extends StatelessWidget {
  const DealSheet({super.key, required this.deal});

  final Deal deal;

  static Future<void> show(BuildContext context, Deal deal) =>
      showPanel(context, (_) => DealSheet(deal: deal));

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    final venue = CsunDining.byId(deal.store.venueId);
    final now = state.openNow(venue);
    return PanelBody(title: deal.name, children: [
      const SizedBox(height: 4),
      Text(
          '${deal.store.name}, ${venue.walkFrom(state.home)} min walk '
          'from ${state.home.label}',
          style: BBText.body.copyWith(color: c.muted)),
      const SizedBox(height: 16),
      for (final (label, value) in [
        ('Price', '\$${deal.price.toStringAsFixed(2)}'),
        if (deal.regularPrice case final regular?)
          ('Usual price', '\$${regular.toStringAsFixed(2)}'),
        (
          'Protein',
          deal.proteinGrams == 0
              ? '0 g'
              : '${deal.proteinGrams} g, or '
                  '${deal.proteinPerDollar.toStringAsFixed(1)} g for each dollar'
        ),
        ('Calories', '${deal.calories}'),
        (
          'Now',
          '${now.open ? 'Open' : 'Closed'}'
              '${now.confirmed ? ', from the CSUN app' : ', by our estimated hours'}'
        ),
      ])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: _Fact(label, value),
        ),
      const SizedBox(height: 12),
      Text(deal.aiReasoning, style: BBText.body.copyWith(color: c.ink)),
      const SizedBox(height: 16),
      const DataTag(DataKind.demo),
      const SizedBox(height: 6),
      Text('${SampleData.notice} Allergens are not listed.',
          style: BBText.caption.copyWith(color: c.muted)),
    ]);
  }
}

/// A name and its value, beside each other or, for large text, below.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final name = Text(label, style: BBText.body.copyWith(color: c.muted));
    final text = Text(value, style: BBText.bodyStrong.copyWith(color: c.ink));
    return MergeSemantics(
      child: BBBreakpoints.isLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, text])
          : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 110, child: name),
              Expanded(child: text),
            ]),
    );
  }
}
