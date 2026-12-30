import 'dart:convert';

import '../../services/ai_proxy_client.dart';
import '../data/models.dart';
import '../data/money.dart';
import '../planner/budget_planner.dart';
import 'agent_tools.dart';
import 'facts.dart';
import 'guardrails.dart';
import 'tool_args.dart';

/// Progress the screen can show while the agent works.
sealed class AgentEvent {
  const AgentEvent();
}

/// The agent finished one lookup.
class ToolUsed extends AgentEvent {
  const ToolUsed(this.name, this.args, this.summary);
  final String name;
  final Map<String, dynamic> args;
  final String summary;
}

/// The final answer. Always the last event.
class AgentAnswer extends AgentEvent {
  const AgentAnswer({
    required this.text,
    required this.source,
    this.meals = const [],
    this.recipes = const [],
    this.groceries,
    this.actions = const [],
    this.note,
    this.rejected = const [],
  });

  final String text;
  final AnswerSource source;

  /// Meals the answer mentions by name.
  final List<Deal> meals;
  final List<Recipe> recipes;

  /// The grocery plan it made, if any.
  final BudgetPlan? groceries;

  /// Changes waiting for the student's confirmation.
  final List<ProposedAction> actions;

  /// Something the app adds under the answer, such as an allergy reminder.
  final String? note;

  /// Why earlier drafts from the model were not shown. For evaluation.
  final List<String> rejected;
}

enum AnswerSource {
  /// Written by the model, and passed every check in `guardrails.dart`.
  model,

  /// Written by code, because the model was unavailable or its answer failed
  /// a check twice.
  fallback,

  /// A fixed reply to an emergency. The model never saw the question.
  safety,
}

/// Answers questions by letting a model call [AgentTools] in a loop.
///
/// Three limits keep it honest: it takes at most [maxSteps] turns, an answer
/// that fails a check is never shown, and changes need the student's approval.
class DiningAgent {
  DiningAgent({required AgentTools tools, AiProxyClient? client})
      : _tools = tools,
        _client = client ?? AiProxyClient();

  final AgentTools _tools;
  final AiProxyClient _client;

  static const maxSteps = 6;
  static const _maxHistory = 12;

  /// Finished turns, in the format the model expects.
  final List<Map<String, dynamic>> _history = [];

  /// [about] says what is on the student's screen. It comes from the app, so
  /// its numbers count as facts.
  Stream<AgentEvent> ask(String question, {String? about}) async* {
    if (replyWithoutModel(question) case final reply?) {
      yield AgentAnswer(text: reply, source: AnswerSource.safety);
      return;
    }
    final turn = <Map<String, dynamic>>[
      {
        'role': 'user',
        'content': about == null ? question : '$about\n\n$question',
      },
    ];
    final facts = Facts()
      ..addText(question)
      ..addText(about ?? '');
    for (final message in _history) {
      final content = message['content'] as String;
      switch (message['role']) {
        case 'tool':
          facts.addTool(jsonDecode(content));
        case 'user':
          facts.addText(content);
      }
    }
    final note = mentionsAllergy(question) ? allergyReminder : null;
    final meals = <String, Deal>{};
    final recipes = <String, Recipe>{};
    BudgetPlan? groceries;
    final rejected = <String>[];
    final actions = <ProposedAction>[];
    var corrections = const <Map<String, dynamic>>[];

    for (var step = 0; step < maxSteps; step++) {
      final message = await _nextMessage([..._history, ...turn]);
      if (message == null) break;

      final calls = _toolCalls(message);
      if (calls.isNotEmpty) {
        turn.add({
          'role': 'assistant',
          'content': message['content'] ?? '',
          'tool_calls': [for (final call in calls) call.raw],
        });
        for (final call in calls) {
          final outcome = await _tools.run(call.name, call.args);
          facts.addTool(outcome.data);
          meals.addAll({for (final m in outcome.meals) m.id: m});
          recipes.addAll({for (final r in outcome.recipes) r.id: r});
          groceries = outcome.groceries ?? groceries;
          if (outcome.action case final action?) actions.add(action);
          turn.add({
            'role': 'tool',
            'tool_call_id': call.id,
            'content': jsonEncode(outcome.data),
          });
          yield ToolUsed(call.name, call.args, outcome.summary);
        }
        continue;
      }

      final text = _plain(message['content'] as String? ?? '');
      if (text.isEmpty) break;
      final wrong = problemsIn(text, facts);
      if (wrong.isNotEmpty) rejected.add('${wrong.join(' ')} Draft: $text');
      if (wrong.isEmpty) {
        turn.add({'role': 'assistant', 'content': text});
        // Dropped so that a wrong fact is not in later questions' context.
        _remember([
          for (final message in turn)
            if (!corrections.contains(message)) message,
        ]);
        yield AgentAnswer(
          text: text,
          source: AnswerSource.model,
          actions: actions,
          meals: _mentioned(text, meals.values, (m) => m.name),
          recipes: _mentioned(text, recipes.values, (r) => r.name),
          groceries: groceries,
          note: note,
          rejected: rejected,
        );
        return;
      }

      if (corrections.isNotEmpty) break;
      corrections = [
        {'role': 'assistant', 'content': text},
        {
          'role': 'user',
          'content': '${wrong.join(' ')} Answer the question again.',
        },
      ];
      turn.addAll(corrections);
    }

    yield _fallback(
      question,
      meals: meals.values.toList(),
      recipes: recipes.values.toList(),
      groceries: groceries,
      actions: actions,
      note: note,
      rejected: rejected,
    );
  }

  Future<Map<String, dynamic>?> _nextMessage(
      List<Map<String, dynamic>> messages) async {
    final body =
        await _client.post('agent', {'messages': messages}, retries: 1);
    return switch (body) {
      {'choices': [{'message': final Map<String, dynamic> message}, ...]} =>
        message,
      _ => null,
    };
  }

  /// A plain answer from what the tools found, without the model.
  AgentAnswer _fallback(
    String question, {
    required List<Deal> meals,
    required List<Recipe> recipes,
    required BudgetPlan? groceries,
    required List<ProposedAction> actions,
    required String? note,
    required List<String> rejected,
  }) {
    if (meals.isEmpty &&
        recipes.isEmpty &&
        groceries == null &&
        actions.isEmpty) {
      final budget = amountsIn(question).firstOrNull;
      meals = _tools
          .searchMeals(ToolArgs({
            if (budget != null) 'max_price_usd': budget / 100,
          }))
          .meals;
    }
    const sorry = "I couldn't get a reliable AI answer, so here ";
    final text = switch (null) {
      _ when actions.isNotEmpty => 'Check the change below, then confirm it.',
      _ when groceries != null =>
        '${sorry}is the grocery plan from the app. It comes to '
            '${formatCents(groceries.checkoutCents)} at the store.',
      _ when recipes.isNotEmpty => '${sorry}are recipes that fit your profile.',
      _ when meals.isNotEmpty =>
        '${sorry}are matching campus meals from the app.',
      _ => 'The AI assistant is unavailable right now. Please try again.',
    };
    return AgentAnswer(
      text: text,
      source: AnswerSource.fallback,
      actions: actions,
      groceries: groceries,
      recipes: groceries == null ? recipes.take(3).toList() : const [],
      meals: recipes.isEmpty ? meals.take(3).toList() : const [],
      note: note,
      rejected: rejected,
    );
  }

  /// Swaps the no-break spaces and hyphens some models write for normal ones,
  /// so that meal names and prices can be matched.
  ///
  /// Also keeps only the last answer when the model writes it twice, which
  /// shows up as two sentences joined without a space: "covered.Yes, you".
  static String _plain(String text) => text
      .replaceAll(RegExp('[\u00a0\u202f\u2009]'), ' ')
      .replaceAll('\u2011', '-')
      .split(RegExp(r'(?<=[a-z)][.!?])(?=[A-Z])'))
      .last
      .trim();

  static List<T> _mentioned<T>(
      String text, Iterable<T> items, String Function(T) name) {
    final lower = text.toLowerCase();
    return [
      for (final item in items)
        if (lower.contains(name(item).toLowerCase())) item,
    ];
  }

  /// Keeps recent turns. The oldest are dropped whole, because a tool result
  /// without the call that asked for it is rejected by the API.
  void _remember(List<Map<String, dynamic>> turn) {
    _history.addAll(turn);
    while (_history.length > _maxHistory) {
      final next = _history.indexWhere((m) => m['role'] == 'user', 1);
      if (next < 0) {
        _history.clear();
      } else {
        _history.removeRange(0, next);
      }
    }
  }

  static List<_ToolCall> _toolCalls(Map<String, dynamic> message) => [
        if (message['tool_calls'] case final List<dynamic> calls)
          for (final call in calls)
            if (call
                case {
                  'id': final String id,
                  'function': {
                    'name': final String name,
                    'arguments': final String arguments,
                  },
                })
              _ToolCall(id, name, arguments),
      ];

  /// Forgets the conversation.
  void reset() => _history.clear();

  void dispose() {
    _client.dispose();
    _tools.dispose();
  }
}

class _ToolCall {
  _ToolCall(this.id, this.name, this.arguments) : args = _decode(arguments);

  final String id;
  final String name;
  final String arguments;
  final Map<String, dynamic> args;

  Map<String, dynamic> get raw => {
        'id': id,
        'type': 'function',
        'function': {'name': name, 'arguments': arguments},
      };

  static Map<String, dynamic> _decode(String arguments) {
    try {
      final decoded = jsonDecode(arguments);
      return decoded is Map<String, dynamic> ? decoded : {};
    } on FormatException {
      return {};
    }
  }
}
