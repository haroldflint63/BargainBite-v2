import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../agent/ask_controller.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/responsive_grid.dart';
import 'ask/ask_composer.dart';
import 'ask/ask_conversation.dart';

/// Chat with the dining agent. Shows each lookup as it happens.
class AskScreen extends StatelessWidget {
  const AskScreen({super.key, this.question});

  /// The focus of the question field, for a shortcut that goes there.
  final FocusNode? question;

  static const suggestions = [
    (Icons.restaurant_rounded, 'What should I eat right now?'),
    (Icons.savings_outlined, 'What can I eat for under \$5?'),
    (Icons.shopping_basket_outlined, 'Plan 5 days of groceries for \$40'),
    (Icons.kitchen_outlined, 'What can I cook with my pantry?'),
    (Icons.directions_walk_rounded, 'Is it a good time to walk to Sol Center?'),
    (Icons.schedule_rounded, 'What is open near the library at 7 PM?'),
    (Icons.account_balance_wallet_outlined, 'Will my dining dollars last?'),
    (Icons.add_rounded, 'Add COMP 380 on Tuesday 2 to 4 PM in Jacaranda'),
  ];

  static const _title = 'Ask BargainByte';

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final ask = context.watch<AskController>();
    final turns = ask.turns;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(children: [
              if (turns.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Heading(_title, level: 1, style: BBText.h3),
                      TextButton.icon(
                        onPressed: ask.busy ? null : ask.clear,
                        icon: const Icon(Icons.add_comment_outlined, size: 16),
                        label: const Text('New chat'),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: turns.isEmpty
                    ? _welcome(c, ask)
                    : AskConversation(turns,
                        padding: const EdgeInsets.symmetric(horizontal: 20)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: AskComposer(onSend: ask.ask, focusNode: question),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _welcome(BBColors c, AskController ask) {
    return PageList(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        const PageHeader(
          _title,
          'It looks things up in the app. Code then checks the prices and '
          'numbers before you see the answer.',
        ),
        ResponsiveGrid(minColumnWidth: 300, children: [
          for (final (icon, text) in suggestions)
            GlassCard(
              onTap: () => ask.ask(text),
              child: Row(children: [
                Icon(icon, size: 20, color: c.link),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(text,
                      style: BBText.bodyStrong.copyWith(color: c.ink)),
                ),
              ]),
            ),
        ]),
        const SizedBox(height: 20),
        Text(
          'It can be wrong about what is in food. For an allergy, read the '
          'label and ask the staff. It never changes your schedule or log '
          'until you confirm. Your question, and what the app looks up for '
          'it, are sent to Groq, an AI service. Your name is not.',
          style: BBText.caption.copyWith(color: c.muted),
        ),
      ],
    );
  }
}
