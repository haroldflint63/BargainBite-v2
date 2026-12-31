import 'dart:convert';
import 'dart:io';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/agent/agent_tools.dart';
import 'package:bb_app/v2/agent/dining_agent.dart';
import 'package:bb_app/v2/agent/plain_text.dart';
import 'package:bb_app/v2/agent/tool_args.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/planner/week_planner.dart';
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
      tools: AgentTools(state),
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

  final state = BBAppState(clock: () => DateTime(2026, 9, 14, 12));
  final requests = <List<dynamic>>[];
  late final DiningAgent agent;

  Future<AgentAnswer> ask(String question) async =>
      await agent.ask(question).last as AgentAnswer;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AgentTools tools;
  setUp(() =>
      tools = AgentTools(BBAppState(clock: () => DateTime(2026, 9, 14, 6))));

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

    test('shows no marks for bold type, headings or empty list items', () {
      expect(plainText('Try **Mug Mac and Cheese** (`\$0.70`).'),
          'Try Mug Mac and Cheese (\$0.70).');
      expect(plainText('# Dinner\n* Rice, 5 min\n- Eggs\n• \n•'),
          'Dinner\n• Rice, 5 min\n• Eggs');
      expect(plainText('A 5-minute meal - about 2 * \$3'),
          'A 5-minute meal - about 2 * \$3');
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
    test('meal search applies every filter and sorts', () async {
      final found = await tools.run('search_meals', {
        'max_price_usd': 9,
        'min_protein_grams': 20,
        'sort_by': 'protein',
      });
      final meals = found.meals;
      expect(meals, isNotEmpty);
      // It is 6 AM, so the model is told that the places are closed.
      expect([
        for (final meal in found.data['meals'] as List)
          (meal as Map)['open_now']
      ], everyElement(isFalse));
      expect(meals.every((m) => m.price <= 9 && m.proteinGrams >= 20), isTrue);
      final protein = [for (final m in meals) m.proteinGrams];
      expect(protein, [...protein]..sort((a, b) => b - a));
    });

    test('offers something to cook when nothing on campus matches', () async {
      final found = await tools.run('search_meals', {
        'query': 'warm soup without a kettle',
        'max_price_usd': 2,
      });
      expect(found.meals, isEmpty);
      expect(found.recipes, isNotEmpty);
      expect(found.data['total_matches'], 0);
      expect(found.data['recipes_to_cook'], hasLength(found.recipes.length));
      expect(found.data['left_out'],
          startsWith('Leaves out recipes that need an electric kettle.'));
      for (final r in found.recipes) {
        expect(r.estimatedCost, lessThanOrEqualTo(2), reason: r.name);
        expect(r.needs(Equipment.kettle), isFalse, reason: r.name);
        expect(const FoodRules().allows(r), isTrue, reason: r.name);
      }

      final nothing = await tools.run('search_meals', {'max_price_usd': 0.1});
      expect(nothing.recipes, isEmpty);
      expect(nothing.data, isNot(contains('recipes_to_cook')));
    });

    test('venues default to the current hour and sort by walking time',
        () async {
      expect((await tools.run('find_open_venues', {})).data['venues'], isEmpty);
      final venues = (await tools.run('find_open_venues', {
        'hour': 12,
        'near': 'oviatt',
      }))
          .data['venues'] as List;
      final walks = [for (final v in venues) (v as Map)['walk_minutes'] as int];
      expect(walks.first, lessThan(4));
      expect(walks, [...walks]..sort());
    });

    test('bad arguments return an error the model can read', () async {
      for (final (name, args) in [
        ('nope', <String, dynamic>{}),
        ('search_meals', {'max_price_usd': 'cheap'}),
        ('find_open_venues', {'hour': 99}),
        ('find_open_venues', {'near': 'the moon'}),
        ('get_week_plan', {'day': 2}),
        ('get_week_plan', {'day': 'Someday'}),
        ('propose_goal', {'goal': 'keto'}),
        ('propose_add_class', {'label': 'X', 'day': 'Tuesday'}),
      ]) {
        final outcome = await tools.run(name, args);
        expect(outcome.data, contains('error'), reason: '$name $args');
        expect(outcome.action, isNull);
      }
    });

    test('refuses a class that overlaps another', () async {
      final outcome = await tools.run('propose_add_class', {
        'label': 'COMP 380',
        'day': 'Monday',
        'start_hour': 10,
        'end_hour': 12,
        'building': 'jacarandaHall',
      });
      expect(outcome.data['error'], contains('Overlaps COMP 110'));
    });

    test('buildings can be named in ordinary words', () {
      for (final (name, building) in [
        ('library', CampusBuilding.oviatt),
        ('the Library', CampusBuilding.oviatt),
        ('Jacaranda', CampusBuilding.jacarandaHall),
        ('Jacaranda Hall 1600', CampusBuilding.jacarandaHall),
        ('sierraTower', CampusBuilding.sierraTower),
      ]) {
        expect(findBuilding(name), building, reason: name);
      }
      expect(() => findBuilding('Sierra'), throwsFormatException);
      expect(() => findBuilding('x'), throwsFormatException);
    });

    testWidgets('a walk compares routes and promises nothing', (tester) async {
      final data = (await tester.runAsync(() => tools
              .run('get_walking_route', {'from': 'library', 'to': 'Panda'})))!
          .data;
      final routes = data['routes'] as List;
      expect(routes, hasLength(4));
      expect((routes.first as Map)['walk_minutes'], inInclusiveRange(1, 15));
      expect(data['note'], contains('Estimates'));
    });

    test('recipes never break the profile', () async {
      final state = BBAppState()
        ..setRules(diet: Diet.vegan, avoid: {Allergen.peanuts});
      final tools = AgentTools(state);
      final found = await tools.run('search_recipes', {'query': 'noodles'});
      expect(found.recipes, isNotEmpty);
      expect(found.recipes.every(state.rules.allows), isTrue);
      final ramen =
          await tools.run('get_recipe', {'name': 'Microwave Mug Eggs'});
      expect(ramen.data['does_not_fit_profile'], isNotNull);
    });

    test('a grocery plan fits the budget or says why there is none', () async {
      final plan = await tools.run('plan_groceries', {'budget_usd': 40});
      expect(plan.data['store_total_usd'], lessThanOrEqualTo(40));
      expect(plan.groceries, isNotNull);
      final none = await tools.run('plan_groceries', {'budget_usd': 3});
      expect(none.groceries, isNull);
      expect(none.data['no_plan_because'], contains('over your'));
    });

    test('removing a class and logging a meal wait for the student', () async {
      final state = BBAppState();
      final tools = AgentTools(state);
      final label = state.classes.first.label;
      final remove = await tools.run('propose_remove_class', {'label': label});
      final log = await tools.run('propose_log_meal',
          {'name': 'Burrito', 'cost_usd': 4.25, 'usual_cost_usd': 11});
      expect(state.classes.any((c) => c.label == label), isTrue);
      expect(state.mealLogs, isEmpty);
      remove.action!.apply();
      log.action!.apply();
      expect(state.classes.any((c) => c.label == label), isFalse);
      expect(state.savedThisWeek, 6.75);
      state.undoClasses();
      expect(state.classes.any((c) => c.label == label), isTrue);
    });

    test('planning a meal waits for the student and needs a free slot',
        () async {
      final state = BBAppState()..clearClasses();
      final tools = AgentTools(state);
      const oats = {'recipe': 'Overnight Protein Oats', 'day': 'Tuesday'};
      final plan =
          await tools.run('propose_plan_meal', {...oats, 'meal': 'breakfast'});
      expect(plan.action!.description,
          'Plan Overnight Protein Oats for Tuesday breakfast, every week');
      expect(state.picks, isEmpty);
      plan.action!.apply();
      expect(state.weekPlan.days[1].whereType<DormMeal>().first.recipe.name,
          'Overnight Protein Oats');

      final dinner =
          await tools.run('propose_plan_meal', {...oats, 'meal': 'dinner'});
      expect(dinner.action, isNull);
      expect(dinner.data['error'], contains('It fits Monday breakfast'));

      state.setRules(diet: Diet.vegan);
      final eggs = await tools.run('propose_plan_meal',
          {'recipe': 'Microwave Mug Eggs', 'day': 'Tue', 'meal': 'breakfast'});
      expect(eggs.data['error'], contains('does not fit the profile'));
    });

    test('groceries for a recipe leave out what is in the pantry', () async {
      final state = BBAppState();
      final tools = AgentTools(state);
      const salad = {'recipe': 'Chickpea Lemon Salad'};
      final all = await tools.run('propose_grocery_items', salad);
      expect(all.action!.description, contains('chickpeas'));
      expect(state.shopping, isEmpty);

      state.addPantryItems([
        const PantryItem(name: 'Chickpeas', foodId: 'chickpeas'),
      ]);
      final rest = await tools.run('propose_grocery_items', salad);
      expect(rest.action!.description, isNot(contains('chickpeas')));
      rest.action!.apply();
      expect(state.shopping, isNotEmpty);
      final list = (await tools.run('get_pantry', {})).data['grocery_list'];
      expect(list, [for (final item in state.shopping) item.label]);
    });

    test('match the schemas the server gives the model', () async {
      final server = File('../api/_agent.mjs').readAsStringSync();
      final declared = RegExp(r"\btool\(\s*'(\w+)'")
          .allMatches(server)
          .map((m) => m.group(1))
          .toSet();
      expect(declared, tools.names);
    });
  });

  test('an emergency never reaches the model', () async {
    final h = _Harness([]);
    final answer = await h.ask("I can't breathe after eating peanuts");
    expect(answer.source, AnswerSource.safety);
    expect(answer.text, contains('911'));
    expect(h.requests, isEmpty);
  });

  test('an allergy question always gets the reminder', () async {
    final h = _Harness([
      _says('It is peanut-free.'),
      _says('The app cannot tell. Check the label.'),
    ]);
    final answer = await h.ask('Is the burrito ok with a peanut allergy?');
    expect(answer.text, 'The app cannot tell. Check the label.');
    expect(answer.note, contains('Read the label'));
  });
}
