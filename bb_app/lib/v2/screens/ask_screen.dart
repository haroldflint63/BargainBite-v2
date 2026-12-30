import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../agent/ask_controller.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import '../widgets/responsive_grid.dart';
import 'ask/ask_turn_view.dart';
import 'ask/voice_button.dart';

/// Chat with the dining agent. Shows each lookup as it happens.
class AskScreen extends StatefulWidget {
  const AskScreen({super.key});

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

  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final ask = context.read<AskController>();
    if (ask.busy || text.trim().isEmpty) return;
    _input.clear();
    // On the web, the browser field loses focus when the page changes under it
    // but Flutter does not notice. Letting go here makes the next focus real.
    _focus.unfocus();
    await ask.ask(text);
    // Phones keep the keyboard closed so that it does not cover the answer.
    if (mounted && MediaQuery.sizeOf(context).width >= BBBreakpoints.wide) {
      _focus.requestFocus();
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: BBTokens.med,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final ask = context.watch<AskController>();
    final turns = ask.turns;
    if (turns.isNotEmpty) _scrollToEnd();

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(children: [
              if (turns.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: TextButton.icon(
                      onPressed: ask.busy ? null : ask.clear,
                      icon: const Icon(Icons.add_comment_outlined, size: 16),
                      label: const Text('New chat'),
                    ),
                  ),
                ),
              Expanded(
                child: turns.isEmpty
                    ? _welcome(c)
                    // Not a lazy list: that would rebuild old turns, and replay
                    // their entrance, each time they scroll back into view.
                    : SingleChildScrollView(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
              _composer(c, ask.busy),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _welcome(BBColors c) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        const PageHeader(
          'Ask BargainByte',
          'It looks things up in the app. Code then checks the prices and '
              'numbers before you see the answer.',
        ),
        ResponsiveGrid(minColumnWidth: 300, children: [
          for (final (icon, text) in AskScreen.suggestions)
            Semantics(
              button: true,
              child: GlassCard(
                padding: const EdgeInsets.all(16),
                onTap: () => _send(text),
                child: Row(children: [
                  Icon(icon, size: 20, color: c.brand),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(text,
                        style: BBText.bodyStrong.copyWith(color: c.ink)),
                  ),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 20),
        Text(
          'It can be wrong about what is in food. For an allergy, read the '
          'label and ask the venue. It never changes your schedule or log '
          'until you confirm.',
          style: BBText.caption.copyWith(color: c.muted),
        ),
      ],
    );
  }

  Widget _composer(BBColors c, bool busy) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Container(
        padding: const EdgeInsets.only(left: 16, right: 6),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(BBTokens.r24),
          border: Border.all(color: c.divider),
        ),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _input,
              focusNode: _focus,
              maxLength: 400,
              textInputAction: TextInputAction.send,
              onSubmitted: _send,
              decoration: InputDecoration(
                hintText: 'Ask about food, recipes or your week',
                hintStyle: BBText.body.copyWith(color: c.muted),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                counterText: '',
              ),
              style: BBText.body.copyWith(color: c.ink),
            ),
          ),
          if (kIsWeb && AppConfig.hasAiProxy && !busy)
            VoiceButton(onText: _send),
          IconButton(
            tooltip: 'Send',
            onPressed: busy ? null : () => _send(_input.text),
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.arrow_upward_rounded, color: c.brand),
          ),
        ]),
      ),
    );
  }
}
