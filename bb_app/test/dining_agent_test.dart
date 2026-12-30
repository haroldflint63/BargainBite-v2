import 'dart:convert';
import 'dart:io';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/agent/agent_tools.dart';
import 'package:bb_app/v2/agent/dining_agent.dart';
import 'package:bb_app/v2/agent/price_check.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _says(String text) => {'content': text};

Map<String, dynamic> _calls(String name, Map<String, dynamic> args) => {
      'content': null,
      'tool_calls': [
        {
          'id': 'call-$name',
          'type': 'function',
          'function': {'name': name, 'arguments': jsonEncode(args)},
        },
      ],
    };

/// An agent whose model replies with [script], in order.
class _Harness {
  _Harness(List<Map<String, dynamic>> script) {
    agent = DiningAgent(
      tools: AgentTools(state, clock: () => DateTime(2026, 9, 14, 12)),
      client: AiProxyClient(
        baseUrl: 'https://app.test/api/ai',
        client: MockClient((request) async {
          requests.add((jsonDecode(request.body) as Map)['messages'] as List);
          if (script.isEmpty) return http.Response('', 400);
          final reply = {
            'choices': [
              {'message': script.removeAt(0)},
            ],
          };
          return http.Response.bytes(utf8.encode(jsonEncode(reply)), 200);
        }),
      ),
    );
  }

  final state = BBAppState();
  final requests = <List<dynamic>>[];
  late final DiningAgent agent;

  Future<AgentAnswer> ask(String question) async =>
      await agent.ask(question).last as AgentAnswer;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AgentTools tools;
  setUp(() =>
      tools = AgentTools(BBAppState(), clock: () => DateTime(2026, 9, 14, 6)));

  group('agent', () {
    test('runs the tool the model asks for and attaches the meal', () async {
      final h = _Harness([
        _calls('search_meals', {'max_price_usd': 5, 'query': 'burrito'}),
        _says('Get the Bean & Rice Burrito for \$4.25.'),
      ]);
      final events = await h.agent.ask('cheap burrito?').toList();
      expect((events.first as ToolUsed).name, 'search_meals');
      final answer = events.last as AgentAnswer;
      expect(answer.source, AnswerSource.model);
      expect(answer.meals.single.name, 'Bean & Rice Burrito');
      expect(h.requests.last.last, containsPair('role', 'tool'));
    });

    test('matches meals and prices written with no-break spaces', () async {
      final h = _Harness([
        _calls('search_meals', {'query': 'coffee'}),
        _says('Drip Coffee 16\u202foz is \$\u00a02.25.'),
        _says('Drip Coffee 16\u202foz is \$\u00a09.99.'),
      ]);
      final answer = await h.ask('coffee?');
      expect(answer.meals.single.name, 'Drip Coffee 16 oz');
      expect((await h.ask('sure?')).source, AnswerSource.fallback);
    });

    test('keeps one answer when the model writes it twice', () async {
      final h = _Harness([
        _says('You have plenty for the week.Yes, you have plenty.'),
        _says('Matador Mercado opens at 10 a.m. Try the U.S. burrito.'),
      ]);
      expect((await h.ask('enough?')).text, 'Yes, you have plenty.');
      expect((await h.ask('open?')).text,
          'Matador Mercado opens at 10 a.m. Try the U.S. burrito.');
    });

    test('a made-up price is sent back once and then corrected', () async {
      final h = _Harness([
        _calls('search_meals', {'query': 'burrito'}),
        _says('The burrito is \$3.10.'),
        _says('The burrito is \$4.25.'),
        _says('It was \$3.10.'),
        _says('Still \$3.10.'),
      ]);
      expect((await h.ask('burrito?')).text, 'The burrito is \$4.25.');

      // The rejected price must not count as verified in the next question.
      expect((await h.ask('how much?')).source, AnswerSource.fallback);
      expect(jsonEncode(h.requests[3]), isNot(contains('3.10')));
    });

    test('a price that stays wrong is never shown', () async {
      final h = _Harness([
        _says('Tacos are \$1.99.'),
        _says('Really, \$1.99.'),
      ]);
      final answer = await h.ask('tacos?');
      expect(answer.source, AnswerSource.fallback);
      expect(answer.text, isNot(contains('1.99')));
    });

    test('falls back to real meals within budget when the AI is down',
        () async {
      final answer = await _Harness([]).ask('lunch under \$5');
      expect(answer.source, AnswerSource.fallback);
      expect(answer.meals, isNotEmpty);
      expect(answer.meals.every((m) => m.price <= 5), isTrue);
    });

    test('stops after maxSteps if the model keeps calling tools', () async {
      final h = _Harness(List.generate(20, (_) => _calls('get_week_plan', {})));
      expect((await h.ask('plan?')).source, AnswerSource.fallback);
      expect(h.requests, hasLength(DiningAgent.maxSteps));
    });

    test('changes nothing until the student confirms', () async {
      final h = _Harness([
        _calls('propose_goal', {'goal': 'highProtein'}),
        _says('Confirm it on screen.'),
      ]);
      final before = h.state.goal;
      final answer = await h.ask('switch to high protein');
      expect(h.state.goal, before);
      answer.actions.single.apply();
      expect(h.state.goal, MealGoal.highProtein);
    });

    test('long chats keep whole turns', () async {
      final h = _Harness([
        for (var i = 0; i < 8; i++) ...[
          _calls('find_open_venues', {}),
          _says('Several places are open.'),
        ],
      ]);
      for (var i = 0; i < 8; i++) {
        await h.ask('open now?');
      }
      for (final messages in h.requests) {
        expect((messages.first as Map)['role'], 'user');
        expect(messages.length, lessThanOrEqualTo(16));
      }
    });
  });

  group('tools', () {
    test('meal search applies every filter and sorts', () {
      final meals = tools.run('search_meals', {
        'max_price_usd': 9,
        'min_protein_grams': 20,
        'sort_by': 'protein',
      }).meals;
      expect(meals, isNotEmpty);
      expect(meals.every((m) => m.price <= 9 && m.proteinGrams >= 20), isTrue);
      final protein = [for (final m in meals) m.proteinGrams];
      expect(protein, [...protein]..sort((a, b) => b - a));
    });

    test('venues default to the current hour and sort by walking time', () {
      expect(tools.run('find_open_venues', {}).data['venues'], isEmpty);
      final venues = tools.run('find_open_venues', {
        'hour': 12,
        'near': 'oviatt',
      }).data['venues'] as List;
      final walks = [for (final v in venues) (v as Map)['walk_minutes'] as int];
      expect(walks.first, lessThan(4));
      expect(walks, [...walks]..sort());
    });

    test('bad arguments return an error the model can read', () {
      for (final (name, args) in [
        ('nope', <String, dynamic>{}),
        ('search_meals', {'max_price_usd': 'cheap'}),
        ('find_open_venues', {'hour': 99}),
        ('find_open_venues', {'near': 'the moon'}),
        ('get_week_plan', {'day': 7}),
        ('propose_goal', {'goal': 'keto'}),
        ('propose_add_class', {'label': 'X', 'day': 1}),
      ]) {
        final outcome = tools.run(name, args);
        expect(outcome.data, contains('error'), reason: '$name $args');
        expect(outcome.action, isNull);
      }
    });

    test('refuses a class that overlaps another', () {
      final outcome = tools.run('propose_add_class', {
        'label': 'COMP 380',
        'day': 0,
        'start_hour': 10,
        'end_hour': 12,
        'building': 'jacarandaHall',
      });
      expect(outcome.data['error'], contains('Overlaps COMP 110'));
    });

    test('match the schemas the server gives the model', () {
      final server = File('../api/_agent.mjs').readAsStringSync();
      final declared = RegExp(r"\btool\(\s*'(\w+)'")
          .allMatches(server)
          .map((m) => m.group(1))
          .toSet();
      expect(declared, AgentTools.names);
      for (final building in CampusBuilding.values) {
        expect(server, contains("'${building.name}'"));
      }
    });
  });

  test('price check reads nested fields and different spellings', () {
    final verified = verifiedAmounts({
      'meals': [
        {'price_usd': 4.25, 'protein_grams': 22},
      ],
      'summary': 'leaves \$54.00',
    });
    expect(verified, {425, 5400});
    expect(unverifiedAmounts('\$4.25 and \$54, 22 g', verified), isEmpty);
    expect(unverifiedAmounts('\$22 or \$1,000.50', verified), {2200, 100050});
  });
}
