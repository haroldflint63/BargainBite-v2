import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../agent/ask_controller.dart';
import '../../theme/bb_theme.dart';
import 'ask_turn_view.dart';

/// Questions and their answers. A new question moves to the top, so that its
/// answer is read from the start and not from its last card.
class AskConversation extends StatefulWidget {
  const AskConversation(this.turns, {super.key, this.padding});

  final List<AskTurn> turns;
  final EdgeInsets? padding;

  @override
  State<AskConversation> createState() => _AskConversationState();
}

class _AskConversationState extends State<AskConversation> {
  final _places = Expando<GlobalKey>();
  (AskTurn, bool answered)? _shown;

  void _show(AskTurn turn) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_places[turn]?.currentContext case final place?) {
        Scrollable.ensureVisible(place,
            duration: BBTokens.med, curve: Curves.easeOutCubic);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final newest = (widget.turns.last, widget.turns.last.answer != null);
    if (newest != _shown) _show(newest.$1);
    _shown = newest;
    // Not a lazy list: that would rebuild old turns, and replay their entrance,
    // each time they scroll back into view.
    return SingleChildScrollView(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final turn in widget.turns)
            AskTurnView(
              key: _places[turn] ??= GlobalKey(),
              turn: turn,
              onDecide: (action, accept) => context
                  .read<AskController>()
                  .decide(turn, action, accept: accept),
            ),
        ],
      ),
    );
  }
}
