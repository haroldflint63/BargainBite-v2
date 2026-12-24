import 'package:flutter/foundation.dart';

import 'agent_tools.dart';
import 'dining_agent.dart';

/// One question and everything the agent did to answer it.
class AskTurn {
  AskTurn(this.question);

  final String question;
  final List<ToolUsed> steps = [];
  AgentAnswer? answer;

  /// Whether the student accepted each proposed change. Missing means pending.
  final Map<ProposedAction, bool> decisions = {};
}

/// Holds the conversation, so it survives switching tabs.
class AskController extends ChangeNotifier {
  AskController(this._agent);

  final DiningAgent _agent;
  final List<AskTurn> _turns = [];
  bool _disposed = false;

  List<AskTurn> get turns => List.unmodifiable(_turns);
  bool get busy => _turns.isNotEmpty && _turns.last.answer == null;

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || busy) return;
    final turn = AskTurn(text);
    _turns.add(turn);
    notifyListeners();

    await for (final event in _agent.ask(text)) {
      if (_disposed) return;
      switch (event) {
        case ToolUsed():
          turn.steps.add(event);
        case AgentAnswer():
          turn.answer = event;
      }
      notifyListeners();
    }
  }

  void clear() {
    if (busy) return;
    _turns.clear();
    _agent.reset();
    notifyListeners();
  }

  void decide(AskTurn turn, ProposedAction action, {required bool accept}) {
    if (turn.decisions.containsKey(action)) return;
    turn.decisions[action] = accept;
    if (accept) action.apply();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _agent.dispose();
    super.dispose();
  }
}
