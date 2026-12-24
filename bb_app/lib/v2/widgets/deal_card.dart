import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/bb_theme.dart';
import 'bb_widgets.dart';

class DealCard extends StatefulWidget {
  const DealCard({super.key, required this.deal, this.onTap});
  final Deal deal;
  final VoidCallback? onTap;

  @override
  State<DealCard> createState() => _DealCardState();
}

class _DealCardState extends State<DealCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final deal = widget.deal;
    final pct = deal.savingsPct;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: GlassCard(
          onTap: widget.onTap,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Hero(
                tag: 'deal-${deal.id}',
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        deal.store.brandColor.withValues(alpha: 0.18),
                        deal.store.brandColor.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: deal.imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: deal.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Center(
                            child: Text(deal.emoji,
                                style: const TextStyle(fontSize: 28)),
                          ),
                          errorWidget: (_, __, ___) => Center(
                            child: Text(deal.emoji,
                                style: const TextStyle(fontSize: 28)),
                          ),
                          fadeInDuration: const Duration(milliseconds: 220),
                        )
                      : Center(
                          child: Text(deal.emoji,
                              style: const TextStyle(fontSize: 28)),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BBText.bodyStrong.copyWith(color: c.ink)),
                    const SizedBox(height: 2),
                    Text('${deal.store.emoji}  ${deal.store.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BBText.caption.copyWith(color: c.muted)),
                    const SizedBox(height: 2),
                    Text(
                        '${deal.proteinGrams} g protein · ${deal.calories} cal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BBText.caption.copyWith(color: c.muted)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final b in deal.badges.take(2)) b.build()
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('\$${deal.price.toStringAsFixed(2)}',
                      style: BBText.h3.copyWith(color: c.ink, fontSize: 18)),
                  if (pct != null)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: BBTokens.successGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('-${pct.toStringAsFixed(0)}%',
                          style: BBText.caption.copyWith(
                              color: BBTokens.successGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 11)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AIReasoningSheet extends StatelessWidget {
  const AIReasoningSheet({super.key, required this.deal});
  final Deal deal;

  static Future<void> show(BuildContext context, Deal deal) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AIReasoningSheet(deal: deal),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scroll) {
        return Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Text(deal.emoji, style: const TextStyle(fontSize: 36)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(deal.name, style: BBText.h2.copyWith(color: c.ink)),
                      Text(
                          '${deal.store.name} · \$${deal.price.toStringAsFixed(2)}',
                          style: BBText.caption.copyWith(color: c.muted)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              _row(c, 'Per serving',
                  '\$${deal.pricePerServing.toStringAsFixed(2)}'),
              _row(c, 'Protein',
                  '${deal.proteinGrams}g (${deal.proteinPerDollar.toStringAsFixed(1)}g/\$)'),
              _row(c, 'Calories',
                  '${deal.calories} (${deal.caloriesPerDollar.toStringAsFixed(0)}/\$)'),
              const SizedBox(height: 20),
              _section(c, 'Why this deal', Icons.lightbulb_outline_rounded,
                  deal.aiReasoning),
              if (deal.alternatives.isNotEmpty) ...[
                const SizedBox(height: 12),
                _list(c, 'Alternatives', Icons.compare_arrows_rounded,
                    deal.alternatives),
              ],
              if (deal.storeBrandSwap != null) ...[
                const SizedBox(height: 12),
                _section(c, 'Smart swap', Icons.swap_horiz_rounded,
                    deal.storeBrandSwap!),
              ],
              if (deal.bulkSavings != null) ...[
                const SizedBox(height: 12),
                _section(
                  c,
                  'Combo math',
                  Icons.calculate_rounded,
                  'Bundle saves \$${deal.bulkSavings!.toStringAsFixed(2)} vs. buying separately.',
                ),
              ],
              const SizedBox(height: 24),
              GradientButton(
                label: 'Got it',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(BBColors c, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: BBText.body.copyWith(color: c.muted)),
            Text(value, style: BBText.bodyStrong.copyWith(color: c.ink)),
          ],
        ),
      );

  Widget _section(BBColors c, String title, IconData icon, String body) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 16, color: c.brand),
            const SizedBox(width: 6),
            Text(title.toUpperCase(),
                style: BBText.overline.copyWith(color: c.muted)),
          ]),
          const SizedBox(height: 8),
          Text(body, style: BBText.body.copyWith(color: c.ink)),
        ],
      ),
    );
  }

  Widget _list(BBColors c, String title, IconData icon, List<String> items) {
    return _section(
      c,
      title,
      icon,
      items.map((i) => '• $i').join('\n'),
    );
  }
}
