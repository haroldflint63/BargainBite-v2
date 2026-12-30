import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../agent/ask_controller.dart';
import '../../nav.dart';
import '../../theme/bb_theme.dart';
import '../ask/ask_composer.dart';

/// Cooking questions for the assistant. Its answers open on the Ask page.
class ChefPane extends StatelessWidget {
  const ChefPane({super.key});

  static const _examples = [
    'What can I cook with my pantry?',
    'Find a microwave dinner under \$2',
    'A high-protein breakfast that needs no cooking',
    'What can I make with oats and a banana?',
    'A vegan dinner I can make with a kettle',
    'Plan 5 days of groceries for \$40',
  ];

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final ask = context.watch<AskController>();
    Future<void> send(String question) {
      final answered = ask.ask(question);
      context.read<AppNav>().open(AppPage.ask);
      return answered;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('What do you feel like eating?',
            style: BBText.h2.copyWith(color: c.ink)),
        const SizedBox(height: 4),
        Text(
          'The AI chef searches these recipes and knows your equipment, diet, '
          'allergens and pantry. Code checks its prices and numbers.',
          style: BBText.body.copyWith(color: c.muted),
        ),
        const SizedBox(height: 16),
        AskComposer(onSend: send, hint: 'Describe a meal or an ingredient'),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final text in _examples)
            ActionChip(
              label: Text(text),
              onPressed: ask.busy ? null : () => send(text),
            ),
        ]),
      ],
    );
  }
}
