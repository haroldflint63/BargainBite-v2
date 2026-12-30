import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/sample_data.dart';
import '../theme/bb_theme.dart';
import 'bb_widgets.dart';

/// One menu item as a list row.
class DealCard extends StatelessWidget {
  const DealCard({super.key, required this.deal, this.onTap});

  final Deal deal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final saving = deal.savingsPct;
    final image = deal.imageUrl;
    final tile = ColoredBox(
        color: c.divider,
        child: Icon(Icons.restaurant_rounded, color: c.muted));
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(BBTokens.r12),
          child: SizedBox.square(
            dimension: 72,
            child: image == null
                ? tile
                : Image.network(image,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => tile),
          ),
        ),
        const SizedBox(width: 14),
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
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('\$${deal.price.toStringAsFixed(2)}',
              style: BBText.h3.copyWith(color: c.ink)),
          if (saving != null)
            Text('${saving.toStringAsFixed(0)}% off',
                style: BBText.caption.copyWith(color: c.good)),
        ]),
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
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(deal.name, style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 4),
          Text(
              '${deal.store.name}, ${venue.walkFrom(state.home)} minutes on foot '
              'from ${state.home.label}',
              style: BBText.body.copyWith(color: c.muted)),
          const SizedBox(height: 16),
          for (final (label, value) in [
            ('Price', '\$${deal.price.toStringAsFixed(2)}'),
            if (deal.regularPrice case final regular?)
              ('Usual price', '\$${regular.toStringAsFixed(2)}'),
            (
              'Protein',
              '${deal.proteinGrams} g, or '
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
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                    width: 110,
                    child: Text(label,
                        style: BBText.body.copyWith(color: c.muted))),
                Expanded(
                    child: Text(value,
                        style: BBText.bodyStrong.copyWith(color: c.ink))),
              ]),
            ),
          const SizedBox(height: 12),
          Text(deal.aiReasoning, style: BBText.body.copyWith(color: c.ink)),
          const SizedBox(height: 16),
          const DataTag(DataKind.demo),
          const SizedBox(height: 6),
          Text('${SampleData.notice} Allergens are not listed.',
              style: BBText.caption.copyWith(color: c.muted)),
        ],
      ),
    );
  }
}
