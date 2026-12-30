import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../agent/ask_controller.dart';
import '../../data/recipe.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import 'ask_composer.dart';
import 'ask_turn_view.dart';

/// Questions about one recipe. The page under it keeps running, so timers do
/// not stop while the student asks.
class AskRecipePanel extends StatelessWidget {
  const AskRecipePanel(this.recipe, {super.key, this.step});

  final Recipe recipe;

  /// The step the student is on, counted from 0.
  final int? step;

  static Future<void> show(BuildContext context, Recipe recipe, {int? step}) =>
      showPanel(context, (_) => AskRecipePanel(recipe, step: step));

  static const _examples = [
    'What can I use instead of an ingredient I do not have?',
    'How do I know when it is done?',
    'How long do leftovers keep?',
  ];

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final ask = context.watch<AskController>();
    final turns = ask.turns.where((t) => t.recipeId == recipe.id).toList();
    Future<void> send(String question) =>
        ask.ask(question, recipe: recipe, step: step);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ask the AI chef', style: BBText.h2.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(
              step == null
                  ? 'About ${recipe.name}'
                  : 'About ${recipe.name}, step ${step! + 1}',
              style: BBText.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                reverse: turns.isNotEmpty,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (turns.isEmpty)
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final text in _examples)
                          ActionChip(
                            label: Text(text),
                            onPressed: ask.busy ? null : () => send(text),
                          ),
                      ]),
                    for (final turn in turns)
                      AskTurnView(
                        key: ObjectKey(turn),
                        turn: turn,
                        onDecide: (action, accept) =>
                            ask.decide(turn, action, accept: accept),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            AskComposer(onSend: send, hint: 'Ask about this recipe'),
          ],
        ),
      ),
    );
  }
}
