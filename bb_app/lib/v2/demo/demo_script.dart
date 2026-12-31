import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../services/ai_proxy_client.dart';
import '../agent/agent_tools.dart';
import '../agent/dining_agent.dart';
import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/money.dart';
import '../data/recipes.dart';
import '../data/student_data.dart';
import '../planner/budget_planner.dart';
import '../recommend/recommender.dart';
import '../search/recipe_retriever.dart';
import '../services/forecast_service.dart';
import '../services/supabase_service.dart';
import '../data/data_kind.dart';

/// Where what a step shows comes from.
enum DemoSource {
  simulated('Made-up student'),
  computed('Computed now, on your device'),
  scripted('Scripted model, real checks'),
  live('Live service'),
  saved('Saved result');

  const DemoSource(this.label);
  final String label;
}

/// What one step found: lines of label and value, and what it means.
class DemoResult {
  const DemoResult(this.source, this.lines, {this.takeaway, this.recipe});

  final DemoSource source;
  final List<(String, String)> lines;
  final String? takeaway;

  /// A recipe the visitor can open, for its video.
  final Recipe? recipe;
}

class DemoStep {
  const DemoStep(this.icon, this.title, this.about, this.run,
      {this.showsPlants = false});

  final IconData icon;
  final String title;
  final String about;
  final Future<DemoResult> Function() run;

  /// Shows the vegetation picture under the lines.
  final bool showsPlants;
}

/// A tour that runs the app's own code on a made-up student.
///
/// The student lives only in memory, at a fixed time and with fixed weather,
/// so every visitor sees the same thing and nobody's saved data changes. Only
/// the weather step reads [live] data.
class DemoScript {
  DemoScript(this.live);

  final BBAppState live;

  /// A Tuesday, 55 minutes before class.
  static final _time = DateTime(2026, 9, 15, 11, 5);

  final _student = BBAppState(
    supabase: SupabaseService.offline(),
    forecast: _FixedForecast(),
    clock: () => _time,
  );
  late final _tools = AgentTools(_student);
  final _withVideo = SampleRecipes.all.where((r) => r.videoUrl != null);
  final _search = RecipeRetriever();

  void dispose() {
    _tools.dispose();
    _search.dispose();
    _student.dispose();
  }

  late final steps = [
    DemoStep(Icons.savings_outlined, 'Set a weekly food budget',
        'A student starts with a limit. Every suggestion respects it.',
        () async {
      await _student.refreshForecast();
      _student
        ..setWeeklyBudget(45)
        ..clearClasses();
      return DemoResult(DemoSource.simulated, [
        ('Weekly budget', '\$${_student.weeklyBudget.toStringAsFixed(2)}'),
        ('Kitchen', 'Mini fridge, microwave and kettle'),
      ]);
    }),
    DemoStep(
        Icons.event_available_outlined,
        'Add a class',
        'The assistant can prepare a change, but only Confirm makes it. Here '
            'the demo confirms.', () async {
      final before = _student.classes.length;
      final change = await _tools.run('propose_add_class', {
        'label': 'COMP 380',
        'day': 'Tuesday',
        'start_hour': 12,
        'end_hour': 14,
        'building': 'Jacaranda',
      });
      final waiting = _student.classes.length;
      if (waiting == 0) change.action?.apply();
      return DemoResult(DemoSource.simulated, [
        ('Proposed', '${change.data['proposal']}'),
        ('Classes before confirming', '$before'),
        ('Classes after confirming', '${_student.classes.length}'),
      ]);
    }),
    DemoStep(
      Icons.satellite_alt_outlined,
      'See campus from a satellite',
      'Plant life measured by Sentinel-2, at 10 meters a pixel. A script '
          'worked it out from the red and near-infrared bands.',
      () async {
        final about =
            jsonDecode(await rootBundle.loadString('assets/campus/ndvi.json'))
                as Map<String, dynamic>;
        return DemoResult(
            DemoSource.saved,
            [
              (
                'Campus with dense plants',
                '${((about['green_share'] as num) * 100).round()}%'
              ),
            ],
            takeaway: 'Dark green is dense plants. Tan is buildings and '
                'pavement.');
      },
      showsPlants: true,
    ),
    DemoStep(
        Icons.wb_sunny_outlined,
        'Read the weather and the sunlight',
        'The forecast, official alerts and sunlight seen by a weather '
            'satellite, right now.', () async {
      final forecast = live.forecast;
      final sun = live.conditions.sunlight;
      final seen = sun?.value.lastOrNull;
      final alerts = live.alerts;
      return DemoResult(
        DemoSource.live,
        [
          (
            'Forecast',
            forecast == null
                ? DataKind.unavailable.label
                : '${forecast.temperature}°F, ${forecast.condition}'
          ),
          (
            'Sunlight from satellite',
            seen == null
                ? DataKind.unavailable.label
                : '${seen.total.round()} W/m² at '
                    '${formatMinute(seen.time.hour * 60 + seen.time.minute)}'
          ),
          (
            'Weather alerts',
            alerts == null
                ? DataKind.unavailable.label
                : alerts.isEmpty
                    ? 'None'
                    : alerts.map((a) => a.event).join(', ')
          ),
        ],
        takeaway: 'If a source does not answer, the app says so and carries '
            'on without it.',
      );
    }),
    DemoStep(
        Icons.directions_walk_rounded,
        'Find a walk',
        'A* search over real campus paths. Shade comes from building heights, '
            'mapped trees and the position of the sun.', () async {
      final walk = await _tools
          .run('get_walking_route', {'from': 'library', 'to': 'Sol Center'});
      return DemoResult(DemoSource.computed, [
        for (final route
            in (walk.data['routes'] as List).cast<Map<String, dynamic>>())
          (
            '${route['route']}',
            route['found'] == false
                ? 'No such route'
                : '${route['walk_minutes']} min, ${route['distance']}, '
                    '${route['shade_percent']}% shade'
          ),
      ]);
    }),
    DemoStep(
        Icons.restaurant_rounded,
        'Find food before class',
        'Limits come first: budget, opening hours, diet, equipment and the '
            'time left. A model then ranks what remains.', () async {
      final found = _recommend;
      return DemoResult(
        DemoSource.computed,
        [
          ('Free time', '${found.minutesFree} minutes'),
          for (final r in found.items.take(3)) (r.option.name, _price(r)),
          (
            'Left out by a limit',
            '${found.excluded.values.fold(0, (a, b) => a + b)}'
          ),
        ],
      );
    }),
    DemoStep(
        Icons.manage_search_rounded,
        'Search recipes by meaning',
        'The search compares what words mean, not how they are spelled. '
            'Offline it falls back to keywords.', () async {
      const request = 'light lunch for a hot day';
      final found = await _search.search(request, allow: _student.rules.allows);
      return DemoResult(
        found.byMeaning ? DemoSource.live : DemoSource.computed,
        [
          ('Request', request),
          for (final (i, r) in found.recipes.take(3).indexed)
            ('Match ${i + 1}', r.name),
          ('Method', found.byMeaning ? 'Meaning' : 'Keywords, offline'),
        ],
      );
    }),
    DemoStep(
        Icons.play_circle_outline_rounded,
        'Watch and cook',
        'Recipes show one step at a time, with a timer where it helps. '
            '${_withVideo.length} of ${SampleRecipes.all.length} also have a '
            'related video.', () async {
      final recipe = _withVideo.firstWhere(_student.rules.allows);
      return DemoResult(
        DemoSource.saved,
        [
          ('Recipe', recipe.name),
          ('Video by', recipe.videoCreator ?? 'Unknown'),
        ],
        recipe: recipe,
      );
    }),
    DemoStep(
        Icons.price_check_rounded,
        'Catch a made-up price',
        'Here a scripted model gives a wrong price on purpose. The checks are '
            'the ones the real assistant uses.', () async {
      final meal = _student.deals.firstWhere((d) => d.name.contains('Burrito'));
      final wrong = formatCents((meal.price * 100).round() - 115);
      final agent = _scripted([
        _call('search_meals', {'query': 'burrito'}),
        _say('The ${meal.name} is $wrong.'),
        _say('The ${meal.name} is \$${meal.price.toStringAsFixed(2)}.'),
      ]);
      final answer =
          await agent.ask('How much is a burrito?').last as AgentAnswer;
      return DemoResult(DemoSource.scripted, [
        ('The model said', 'The ${meal.name} is $wrong.'),
        ('Rejected drafts', '${answer.rejected.length}'),
        ('The student saw', answer.text),
      ]);
    }),
    DemoStep(Icons.warning_amber_rounded, 'Warn about an allergen',
        'Allergens are a hard limit. No score can outweigh them.', () async {
      const rules = FoodRules(avoid: {Allergen.peanuts});
      final blocked = [
        for (final r in SampleRecipes.all)
          if (_student.rules.allows(r) && !rules.allows(r)) r,
      ];
      return DemoResult(
        DemoSource.computed,
        [
          ('Student avoids', 'Peanuts'),
          (blocked.first.name, rules.conflict(blocked.first)!),
          ('Recipes hidden', '${blocked.length}'),
        ],
        takeaway: 'BargainByte never says that food is free of an allergen. '
            'Labels and shared kitchens can differ.',
      );
    }),
    DemoStep(
        Icons.shopping_basket_outlined,
        'Plan the groceries',
        'A search picks recipes that share packages, so less food and money '
            'is left over.', () async {
      final request = BudgetRequest(
        budgetCents: 4500,
        rules: _student.rules,
        minProteinPerDay: 50,
      );
      final plan = BudgetPlanner(request).plan() as BudgetPlan;
      return DemoResult(DemoSource.computed, [
        ('Limits', '5 days, 3 meals, \$45, 50 g protein a day'),
        ('Store total', formatCents(plan.checkoutCents)),
        ('Protein a day', '${plan.proteinPerDay(request.days).round()} g'),
        ('Things to buy', '${plan.groceries.length}'),
      ]);
    }),
    DemoStep(
        Icons.lightbulb_outline_rounded,
        'Explain a suggestion',
        'The ranking is a linear model, so its reasons are exact and not a '
            'story told afterwards.', () async {
      final top = _recommend.items.first;
      return DemoResult(DemoSource.computed, [
        ('Suggestion', top.option.name),
        for (final reason in top.reasons())
          (reason.helps ? 'For' : 'Against', reason.text),
      ]);
    }),
    DemoStep(
        Icons.cloud_off_rounded,
        'Lose the connection',
        'The model is switched off here. The app still answers from its own '
            'data, and says that it did.', () async {
      final answer = await _scripted(const [])
          .ask('What can I eat for under \$5?')
          .last as AgentAnswer;
      return DemoResult(DemoSource.computed, [
        ('Answer', answer.text),
        for (final meal in answer.meals)
          (meal.name, '\$${meal.price.toStringAsFixed(2)}'),
      ]);
    }),
    DemoStep(Icons.insights_outlined, 'Measure it',
        'These numbers come from the files that the test scripts write.',
        () async {
      Future<Map<String, dynamic>> read(String name) async =>
          jsonDecode(await rootBundle.loadString('evals/results/$name.json'))
              as Map<String, dynamic>;
      final guard = await read('guardrails');
      final agent = await read('agent');
      final search = await read('search');
      final budget = await read('budget');
      final recall =
          (search['results'] as Map)['Meaning (in the app)']['recall_at_5'];
      return DemoResult(DemoSource.saved, [
        (
          'Answer checks',
          '${guard['handled_correctly']} of ${guard['cases']} cases'
        ),
        (
          'Live assistant questions',
          '${agent['passed']} of ${agent['questions']}'
        ),
        (
          'Recipe search, recall at 5',
          '${((recall as num) * 100).round()}%, from 35% before'
        ),
        (
          'Lowest grocery bill found',
          '${budget['exact_minimum_found']} of ${budget['compared']} plans'
        ),
      ]);
    }),
  ];

  late final _recommend = Recommender(_student).recommend();

  static String _price(Recommendation r) => [
        '\$${r.option.price!.toStringAsFixed(2)}',
        if (r.option.minutes case final minutes?) '$minutes min',
      ].join(', ');

  DiningAgent _scripted(List<Map<String, dynamic>> replies) => DiningAgent(
        tools: AgentTools(_student),
        client: AiProxyClient(
            baseUrl: 'https://demo.invalid', client: _ScriptedModel(replies)),
      );

  static Map<String, dynamic> _say(String text) => {'content': text};

  static Map<String, dynamic> _call(String tool, Map<String, dynamic> args) => {
        'content': null,
        'tool_calls': [
          {
            'id': 'demo',
            'type': 'function',
            'function': {'name': tool, 'arguments': jsonEncode(args)},
          },
        ],
      };
}

/// Plays back replies in order, then refuses. It never uses the network.
class _ScriptedModel extends http.BaseClient {
  _ScriptedModel(List<Map<String, dynamic>> replies) : _replies = [...replies];

  final List<Map<String, dynamic>> _replies;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (_replies.isEmpty) {
      return http.StreamedResponse(const Stream.empty(), 400);
    }
    final body = jsonEncode({
      'choices': [
        {'message': _replies.removeAt(0)},
      ],
    });
    return http.StreamedResponse(Stream.value(utf8.encode(body)), 200);
  }
}

/// A clear September day. Made up, so that the demo is always the same.
class _FixedForecast extends ForecastService {
  @override
  Future<Forecast?> today() async => Forecast(
        temperature: 84,
        code: 0,
        isDay: true,
        hours: [
          for (var hour = 0; hour < 24; hour++)
            HourForecast(
              hour: hour,
              temperature: hour < 8 ? 64 : 84,
              rainChance: 0,
            ),
        ],
      );
}
