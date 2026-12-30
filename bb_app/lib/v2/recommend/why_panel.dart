import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/bb_state.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import 'recommender.dart';

/// Answers "Why is this recommended?" with the model's own numbers.
class WhyPanel extends StatelessWidget {
  const WhyPanel(this.item, {super.key});

  final Recommendation item;

  static Future<void> show(BuildContext context, Recommendation item) =>
      showPanel(context, (_) => WhyPanel(item));

  void _learn(BuildContext context, {required bool more}) {
    final messenger = ScaffoldMessenger.of(context);
    Recommender(context.read<BBAppState>()).learn(item, more: more);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      content: Text(more
          ? 'You will see more food like this.'
          : 'You will see less food like this.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final state = context.watch<BBAppState>();
    final option = item.option;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Why ${option.name}?', style: BBText.h2.copyWith(color: c.ink)),
          const SizedBox(height: 4),
          Text('Compared with the other food that fits you now.',
              style: BBText.body.copyWith(color: c.muted)),
          const SizedBox(height: 16),
          if (item.reasons().isEmpty)
            Text('It is close to average in every way we compare.',
                style: BBText.body.copyWith(color: c.ink)),
          for (final reason in item.reasons())
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Icon(
                  reason.helps
                      ? Icons.add_circle_outline_rounded
                      : Icons.remove_circle_outline_rounded,
                  size: 20,
                  color: reason.helps ? c.good : c.warn,
                  semanticLabel: reason.helps ? 'For' : 'Against',
                ),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(reason.text,
                        style: BBText.body.copyWith(color: c.ink))),
              ]),
            ),
          const SizedBox(height: 8),
          Text(
            [
              option.cooked
                  ? 'It fits your equipment, diet and allergens.'
                  : 'Menu items do not list allergens. Ask before you order.',
              if (state.forecast == null)
                'The weather was not available, so it was not counted.',
              'The ranking was tuned on made-up choices, because BargainByte '
                  'has no data about real students. Your feedback adjusts it on '
                  'this device only.',
            ].join(' '),
            style: BBText.caption.copyWith(color: c.muted),
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            OutlinedButton.icon(
              onPressed: () => _learn(context, more: true),
              icon: const Icon(Icons.thumb_up_outlined, size: 18),
              label: const Text('More like this'),
            ),
            OutlinedButton.icon(
              onPressed: () => _learn(context, more: false),
              icon: const Icon(Icons.thumb_down_outlined, size: 18),
              label: const Text('Less like this'),
            ),
          ]),
        ],
      ),
    );
  }
}
