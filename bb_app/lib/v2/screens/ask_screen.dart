import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../agent/ask_controller.dart';
import '../theme/bb_theme.dart';
import '../widgets/bb_widgets.dart';
import 'ask/ask_turn_view.dart';
import 'ask/voice_button.dart';

/// Chat with the dining agent. Shows each lookup as it happens.
class AskScreen extends StatefulWidget {
  const AskScreen({super.key});

  static const suggestions = [
    (Icons.savings_rounded, 'What can I eat for under \$5?'),
    (Icons.schedule_rounded, 'What is open near the library at 7 PM?'),
    (Icons.fitness_center_rounded, 'Which meal has the most protein?'),
    (Icons.umbrella_rounded, 'Will it rain before my next class?'),
    (Icons.account_balance_wallet_rounded, 'Will my dining dollars last?'),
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
    );
  }

  Widget _welcome(BBColors c) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      children: [
        Text('Ask BargainByte', style: BBText.h1.copyWith(color: c.ink)),
        const SizedBox(height: 6),
        Text(
          'Answers come from the app\'s menu, hours and your schedule. '
          'Prices are checked before you see them.',
          style: BBText.body.copyWith(color: c.muted),
        ),
        const SizedBox(height: 20),
        for (final (i, (icon, text)) in AskScreen.suggestions.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Semantics(
              button: true,
              child: GlassCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                radius: BBTokens.r16,
                onTap: () => _send(text),
                child: Row(children: [
                  Icon(icon, size: 18, color: c.brand),
                  const SizedBox(width: 12),
                  Expanded(
                    child:
                        Text(text, style: BBText.body.copyWith(color: c.ink)),
                  ),
                  Icon(Icons.north_east_rounded, size: 16, color: c.muted),
                ]),
              ),
            ).animate(delay: (50 * i).ms).fadeIn(duration: 260.ms),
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
                hintText: 'Ask about food, hours or your week',
                hintStyle: BBText.body.copyWith(color: c.muted),
                border: InputBorder.none,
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
