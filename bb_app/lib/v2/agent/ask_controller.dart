import 'package:flutter/foundation.dart';

import '../data/recipe.dart';
import 'agent_tools.dart';
import 'dining_agent.dart';

/// One question and everything the agent did to answer it.
class AskTurn {
  AskTurn(this.question, {this.recipeId});

  final String question;

  /// The recipe it was asked about, if any.
  final String? recipeId;
  final List<ToolUsed> steps = [];
  AgentAnswer? answer;

  /// Whether the student accepted each proposed change. Missing means pending.
  final Map<ProposedAction, bool> decisions = {};
}

/// Holds the conversation, so it survives switching tabs.
class AskController extends ChangeNotifier {
  AskController(this._agent, {this.onAnswer});

  final DiningAgent _agent;

  /// Told about every answer, and how long it took.
  final void Function(AgentAnswer answer, Duration time)? onAnswer;
  final List<AskTurn> _turns = [];
  bool _disposed = false;

  List<AskTurn> get turns => List.unmodifiable(_turns);
  bool get busy => _turns.isNotEmpty && _turns.last.answer == null;

  /// The agent is told which [recipe] and [step] the student is looking at.
  /// The first step is 0.
  Future<void> ask(String question, {Recipe? recipe, int? step}) async {
    final text = question.trim();
    if (text.isEmpty || busy) return;
    final turn = AskTurn(text, recipeId: recipe?.id);
    _turns.add(turn);
    notifyListeners();

    final about = recipe == null
        ? null
        : 'I am looking at the recipe "${recipe.name}" (id ${recipe.id})'
            '${step == null ? '.' : ', step ${step + 1}: '
                '${recipe.steps[step]}'}';
    final watch = Stopwatch()..start();
    await for (final event in _agent.ask(text, about: about)) {
      if (_disposed) return;
      switch (event) {
        case ToolUsed():
          turn.steps.add(event);
        case AgentAnswer():
          turn.answer = event;
          onAnswer?.call(event, watch.elapsed);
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
