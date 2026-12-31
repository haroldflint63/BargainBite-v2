import 'package:latlong2/latlong.dart';

import '../campus/campus_map.dart';
import '../campus/route_finder.dart';
import '../campus/walk_planner.dart';
import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/recipe_catalog.g.dart';
import '../data/recipe_search.dart';
import '../data/recipes.dart';
import '../data/sample_data.dart';
import '../data/shopping.dart';
import '../data/student_data.dart';
import '../planner/budget_planner.dart';
import '../planner/week_planner.dart';
import '../recommend/recommender.dart';
import '../search/recipe_retriever.dart';
import '../search/search_request.dart';
import 'tool_args.dart';

/// A change the agent wants to make. Nothing happens until [apply] is called,
/// and only the student's tap on Confirm calls it.
class ProposedAction {
  ProposedAction({required this.description, required this.apply});

  final String description;
  final void Function() apply;
}

/// What a tool found: [data] goes to the model, the rest to the screen.
class ToolOutcome {
  const ToolOutcome({
    required this.data,
    required this.summary,
    this.meals = const [],
    this.recipes = const [],
    this.groceries,
    this.action,
  });

  final Map<String, dynamic> data;
  final String summary;
  final List<Deal> meals;
  final List<Recipe> recipes;
  final BudgetPlan? groceries;
  final ProposedAction? action;
}

/// Runs the tools declared in `api/_agent.mjs` against the app's own data.
///
/// The model chooses a tool and its arguments. Everything it can state as fact
/// comes from here. Field names end in their unit, such as `price_usd` and
/// `protein_grams`, because the guardrails use them to check the answer.
class AgentTools {
  AgentTools(this._state, {RecipeRetriever? search})
      : _search = search ?? RecipeRetriever();

  final BBAppState _state;
  final RecipeRetriever _search;
  WalkPlanner? _walks;

  static const _maxResults = 5;

  late final _tools = <String, Future<ToolOutcome> Function(ToolArgs)>{
    'search_meals': _searchMeals,
    'find_open_venues': (args) async => _findOpenVenues(args),
    'suggest_next_meal': (_) async => _recommend(),
    'get_week_plan': (args) async => _weekPlan(args),
    'get_conditions': (args) async => _conditions(args),
    'get_walking_route': _walkingRoute,
    'search_recipes': _searchRecipes,
    'get_recipe': (args) async => _recipe(args),
    'get_pantry': (_) async => _pantry(),
    'plan_groceries': (args) async => _planGroceries(args),
    'propose_add_class': (args) async => _proposeAddClass(args),
    'propose_remove_class': (args) async => _proposeRemoveClass(args),
    'propose_log_meal': (args) async => _proposeLogMeal(args),
    'propose_plan_meal': (args) async => _proposePlanMeal(args),
    'propose_grocery_items': (args) async => _proposeGroceryItems(args),
    'propose_goal': (args) async => _proposeGoal(args),
  };

  Set<String> get names => _tools.keys.toSet();

  /// Never throws for bad arguments: the error goes back to the model, which
  /// can correct itself.
  Future<ToolOutcome> run(String name, Map<String, dynamic> args) async {
    try {
      final tool = _tools[name];
      if (tool == null) throw FormatException('Unknown tool $name');
      return await tool(ToolArgs(args));
    } on FormatException catch (e) {
      return ToolOutcome(
        data: {'error': e.message},
        summary: 'Needed different details',
      );
    }
  }

  void dispose() => _search.dispose();

  // ---- Eating on campus ----

  ToolOutcome searchMeals(ToolArgs args) {
    final maxPrice = args.number('max_price_usd');
    final minProtein = args.number('min_protein_grams');
    final found = _state.deals
        .where((d) =>
            _matches(args['query'], '${d.name} ${d.store.name}') &&
            (maxPrice == null || d.price <= maxPrice) &&
            (minProtein == null || d.proteinGrams >= minProtein))
        .toList()
      ..sort(switch (args['sort_by']) {
        'protein' => (a, b) => b.proteinGrams.compareTo(a.proteinGrams),
        'protein_per_dollar' => (a, b) =>
            b.proteinPerDollar.compareTo(a.proteinPerDollar),
        'calories' => (a, b) => b.calories.compareTo(a.calories),
        _ => (a, b) => a.price.compareTo(b.price),
      });
    final top = found.take(_maxResults).toList();
    return ToolOutcome(
      data: {
        'total_matches': found.length,
        'note': '${SampleData.notice} Allergens are not listed. When '
            'open_now is false, say that the place is closed now.',
        if (found.isEmpty) 'next': 'Nothing on campus matches. Say so.',
        'meals': [
          for (final d in top)
            {
              'name': d.name,
              'store': d.store.name,
              'open_now': _state.openNow(CsunDining.byId(d.store.venueId)).open,
              'price_usd': d.price,
              'protein_grams': d.proteinGrams,
              'calories': d.calories,
            },
        ],
      },
      summary: 'Searched meals: ${_count(found.length, 'match', 'matches')}',
      meals: top,
    );
  }

  /// Looks for something to cook when nothing on campus matches. Asking the
  /// model to do that was not enough: it often gave up.
  Future<ToolOutcome> _searchMeals(ToolArgs args) async {
    final onCampus = searchMeals(args);
    if (onCampus.meals.isNotEmpty) return onCampus;
    final recipes = await _findRecipes(
      query: args.textOrNull('query'),
      maxCost: args.number('max_price_usd'),
      minProtein: args.number('min_protein_grams'),
    );
    if (recipes.isEmpty) return onCampus;
    return ToolOutcome(
      data: {
        ...onCampus.data,
        'next': 'Nothing on campus matches. Say so, then name up to 3 of '
            'recipes_to_cook with their cost.',
        ..._leftOut(args.textOrNull('query')),
        'recipes_to_cook': _describeRecipes(recipes),
      },
      summary: 'No campus meal matched, so searched recipes',
      recipes: recipes,
    );
  }

  ToolOutcome _findOpenVenues(ToolArgs args) {
    final now = _state.now().hour;
    final hour = args.hour('hour') ?? now;
    final near = args['near'] == null ? null : args.building('near');
    // CSUN's own status only says what is open now.
    final open = hour == now
        ? [
            for (final v in CsunDining.venues)
              if (_state.openNow(v).confirmed
                  ? _state.openNow(v).open
                  : v.isOpenAt(hour))
                v,
          ]
        : CsunDining.openAt(hour);
    if (near != null) {
      open.sort((a, b) => a.walkFrom(near).compareTo(b.walkFrom(near)));
    }
    return ToolOutcome(
      data: {
        'hour_checked': formatHour(hour),
        'note': 'Hours and prices are planning estimates, not published by '
            'CSUN, unless open_confirmed_by_csun is true',
        'venues': [
          for (final v in open.take(_maxResults))
            {
              'name': v.name,
              'kind': v.kind,
              'building': v.location.label,
              'closes': formatHour(v.closeHour),
              if (hour == now)
                'open_confirmed_by_csun': _state.openNow(v).confirmed,
              'average_price_usd': v.avgPrice,
              if (near != null) 'walk_minutes': v.walkFrom(near),
            },
        ],
      },
      summary: 'Checked places at ${formatHour(hour)}: ${open.length} open',
    );
  }

  ToolOutcome _recommend() {
    final found = Recommender(_state).recommend();
    final top = [
      for (final r in found.items.take(_maxResults)) r,
    ];
    return ToolOutcome(
      data: {
        'ranked_by': 'price, protein, time before class, walk, weather, goal '
            'and saved recipes',
        if (found.minutesFree case final minutes?)
          'minutes_until_next_class': minutes,
        'left_out': {
          for (final MapEntry(:key, :value) in found.excluded.entries)
            key.name: value,
        },
        'suggestions': [
          for (final r in top)
            {
              'name': r.option.name,
              r.option.cooked ? 'cook_minutes' : 'serving_minutes':
                  r.option.minutes,
              if (r.option.venue case final venue?) ...{
                'venue': venue.name,
                'walk_minutes': r.option.walkFrom(_state.home),
              },
              'price_usd': r.option.price,
              'protein_grams': r.option.protein,
              'reasons': [
                for (final reason in r.reasons(limit: 3))
                  if (reason.helps) reason.text,
              ],
            },
        ],
      },
      summary: 'Ranked ${_count(found.items.length, 'choice', 'choices')} '
          'for right now',
      meals: top.map((r) => r.option.deal).nonNulls.toList(),
      recipes: top.map((r) => r.option.recipe).nonNulls.toList(),
    );
  }

  // ---- The student's week ----

  ToolOutcome _weekPlan(ToolArgs args) {
    final plan = _state.weekPlan;
    final only = args.day;
    final now = _state.now();
    return ToolOutcome(
      data: {
        'today': WeekPlan.dayNames[now.weekday - 1],
        'time_now': formatMinute(now.hour * 60 + now.minute),
        'goal': _state.goal.name,
        if (_state.exampleSchedule) 'note': 'These are example classes',
        if (_state.nextClass case final next?)
          'next_class': {
            'label': next.block.label,
            'day': WeekPlan.dayNames[next.block.day],
            'starts': formatMinute(next.block.start),
            'place': next.block.placeLabel,
            if (next.start.day == now.day)
              'free_minutes_before': next.start.difference(now).inMinutes,
          },
        'week_total_usd': plan.totalCost,
        'weekly_budget_usd': _state.weeklyBudget,
        'logged_spending_usd': _state.spentThisWeek,
        'dining_balance_usd': _state.diningBalance,
        'dining_dollar_summary': plan.diningPacing(_state.diningBalance),
        'dining_spend_usd': plan.diningDollarCost,
        'dining_left_usd': _state.diningBalance - plan.diningDollarCost,
        'days': [
          for (var d = 0; d < plan.days.length; d++)
            if (only == null || only == d)
              {
                'day': WeekPlan.dayNames[d],
                'classes': [
                  for (final c in _state.classes.where((c) => c.day == d))
                    '${c.label} ${formatMinute(c.start)}-${formatMinute(c.end)} '
                        'at ${c.placeLabel}',
                ],
                'meals': [
                  for (final m in plan.days[d])
                    {
                      'time': formatMinute(m.minute),
                      'meal': m.mealName,
                      switch (m) {
                        DormMeal() => 'cook_in_dorm',
                        CampusMeal() => 'eat_at',
                      }: m.title,
                      'cost_usd': m.cost,
                    },
                ],
              },
        ],
      },
      summary: only == null
          ? 'Read your week plan'
          : 'Read your plan for ${WeekPlan.dayNames[only]}',
    );
  }

  // ---- Weather and walking ----

  ToolOutcome _conditions(ToolArgs args) {
    final asked = args.hour('hour');
    final now = _state.now();
    final forecast = _state.forecast;
    final conditions = _state.conditions;
    final advice = _state.outdoorAt(asked ?? now.hour);
    final seen = conditions.sunlight?.value.lastOrNull;
    return ToolOutcome(
      data: {
        if (forecast == null)
          'forecast': 'unavailable'
        else ...{
          'now': '${forecast.temperature}°F, ${forecast.condition}',
          'hours': [
            for (final h in forecast.hours)
              if (asked == null ? h.hour >= now.hour : h.hour == asked)
                {
                  'time': formatHour(h.hour),
                  'temperature_f': h.temperature,
                  if (h.feelsLike case final feels?) 'feels_like_f': feels,
                  'rain_chance_percent': h.rainChance,
                  if (h.uv case final uv?) 'uv_index': uv.round(),
                },
          ],
          'walking_advice': advice.level.label,
          'advice_reasons': advice.reasons,
        },
        'alerts': switch (_state.alerts) {
          null => 'unavailable',
          final alerts => [
              for (final a in alerts.take(5))
                {
                  'alert': _short(a.headline, a.event),
                  if (a.starts case final time?) 'starts': formatMoment(time),
                  if (a.ends case final time?) 'ends': formatMoment(time),
                },
            ],
        },
        'air_quality': switch (conditions.air?.value) {
          null => 'unavailable',
          final air => {'index': air.index, 'label': air.label},
        },
        'satellite_sunlight': seen == null
            ? 'unavailable'
            : {
                'watts_per_square_meter': seen.total.round(),
                'seen_at': formatMinute(seen.time.hour * 60 + seen.time.minute),
                'source': conditions.sunlight!.source,
              },
      },
      summary: forecast == null
          ? 'Could not get the forecast'
          : 'Checked campus weather and alerts',
    );
  }

  static String _short(String headline, String event) {
    final text = '$event: $headline';
    return text.length <= 200 ? text : text.substring(0, 200);
  }

  Future<ToolOutcome> _walkingRoute(ToolArgs args) async {
    final home = _state.home;
    final from = args['from'] == null
        ? (label: home.label, at: LatLng(home.lat, home.lng))
        : args.place('from');
    final to = args.place('to');
    final walks = _walks ??= WalkPlanner(await CampusMap.load());
    final routes = walks.routes(_state, from.at, to.at, _state.now());
    final advice = _state.outdoorAt(_state.now().hour);
    return ToolOutcome(
      data: {
        'from': from.label,
        'to': to.label,
        'note': 'Estimates from OpenStreetMap paths and building heights. They '
            'do not show closures, or confirm that a path is safe or '
            'accessible',
        'routes': [
          for (final MapEntry(key: choice, value: route) in routes.entries)
            if (route == null)
              {'route': choice.label, 'found': false}
            else
              {
                'route': choice.label,
                'walk_minutes': route.wholeMinutes,
                'distance': formatDistance(route.meters),
                if (route.shade case final shade?)
                  'shade_percent': (shade * 100).round(),
                'stairways': route.steps,
                if (choice == RouteChoice.stepFree)
                  'mapped_as_wheelchair_accessible_percent':
                      (route.checked * 100).round(),
              },
        ],
        if (_state.forecast != null) 'walking_advice': advice.level.label,
        if (advice.reasons.isNotEmpty) 'advice_reasons': advice.reasons,
      },
      summary: 'Found the walk from ${from.label} to ${to.label}',
    );
  }

  // ---- Cooking ----

  /// The closest recipes that fit the student's kitchen, diet and allergens.
  /// Without a [query], the cheapest ones.
  Future<List<Recipe>> _findRecipes({
    String? query,
    num? maxMinutes,
    num? maxCost,
    num? minProtein,
  }) async {
    bool allow(Recipe r) =>
        _state.rules.allows(r) &&
        (maxMinutes == null || (r.totalMinutes ?? 9999) <= maxMinutes) &&
        (maxCost == null || (r.estimatedCost ?? 9999) <= maxCost) &&
        (minProtein == null || (r.proteinGrams ?? 0) >= minProtein);
    final found = query == null
        ? (SampleRecipes.all.where(allow).toList()
          ..sort((a, b) => a.estimatedCost!.compareTo(b.estimatedCost!)))
        : (await _search.search(query, allow: allow)).recipes;
    return found.take(_maxResults).toList();
  }

  /// What the request ruled out, in words that promise nothing.
  static Map<String, String> _leftOut(String? query) => {
        if (SearchRequest(query ?? '').note case final note?)
          'left_out': '$note Write that these recipes "do not list" it, never '
              'that they are free of it.',
      };

  static List<Map<String, Object?>> _describeRecipes(List<Recipe> recipes) => [
        for (final r in recipes)
          {
            'name': r.name,
            'minutes': r.totalMinutes,
            'equipment': r.equipmentLabels,
            'cost_usd': r.estimatedCost,
            'protein_grams': r.proteinGrams,
            'main_ingredients': r.ingredients.take(5).toList(),
          },
      ];

  Future<ToolOutcome> _searchRecipes(ToolArgs args) async {
    final query = args.textOrNull('query');
    final top = await _findRecipes(
      query: query,
      maxMinutes: args.number('max_minutes'),
      maxCost: args.number('max_cost_usd'),
    );
    return ToolOutcome(
      data: {
        'note': "Closest first, and only recipes that fit the student's "
            'equipment, diet and allergens. If none is what they asked for, '
            'say so',
        ..._leftOut(query),
        'recipes': _describeRecipes(top),
      },
      summary: top.isEmpty
          ? 'No recipe fits your profile and limits'
          : 'Searched recipes that fit your profile',
      recipes: top,
    );
  }

  ToolOutcome _recipe(ToolArgs args) {
    final recipe = _closestRecipe(args.text('name', max: 80));
    return ToolOutcome(
      data: {
        'name': recipe.name,
        if (_state.rules.conflict(recipe) case final problem?)
          'does_not_fit_profile': problem,
        'servings': recipe.servings,
        'hands_on_minutes': recipe.minutes,
        'waiting_minutes': recipe.passiveMinutes,
        'equipment': recipe.equipmentLabels,
        'per_serving': {
          'cost_usd': recipe.estimatedCost,
          'calories': recipe.calories,
          'protein_grams': recipe.proteinGrams,
          'carb_grams': recipe.carbGrams,
          'fat_grams': recipe.fatGrams,
          'fiber_grams': recipe.fiberGrams,
        },
        'allergens_in_ingredients': [
          for (final a in recipe.allergens ?? const <Allergen>[]) a.label,
        ],
        'allergen_note': 'From the ingredient list only. Packages and shared '
            'kitchens can add others',
        'ingredients': recipe.ingredients,
        'steps': recipe.steps,
        'video_in_app': recipe.videoUrl != null,
      },
      summary: 'Read the recipe for ${recipe.name}',
      recipes: [recipe],
    );
  }

  static Recipe? _recipeNamed(String name) => SampleRecipes.all
      .where((r) => r.name.toLowerCase() == name.toLowerCase())
      .firstOrNull;

  Recipe _closestRecipe(String name) =>
      _recipeNamed(name) ??
      _search.rankByWords(name).firstOrNull ??
      (throw const FormatException(
          'No recipe has that name. Use search_recipes'));

  ToolOutcome _pantry() {
    final matches = PantryMatch.best(
        SampleRecipes.all.where(_state.rules.allows), _state.pantry);
    final top = matches.take(_maxResults).toList();
    return ToolOutcome(
      data: {
        'pantry': [for (final p in _state.pantry) p.name],
        'grocery_list': [
          for (final item in _state.shopping)
            if (!item.bought) item.label,
        ],
        'recipes': [
          for (final m in top)
            {
              'name': m.recipe.name,
              'still_needed': [
                for (final i in m.missing)
                  catalogFoods[i.foodId]?.label ?? i.text,
              ],
              'minutes': m.recipe.totalMinutes,
              'cost_usd': m.recipe.estimatedCost,
            },
        ],
      },
      summary: _state.pantry.isEmpty
          ? 'Your pantry is empty'
          : 'Checked ${_count(_state.pantry.length, 'pantry item', 'pantry items')}',
      recipes: [for (final m in top) m.recipe],
    );
  }

  static const _meals = ['breakfast', 'lunch', 'dinner'];

  ToolOutcome _planGroceries(ToolArgs args) {
    final budget = args.number('budget_usd') ?? _state.weeklyBudget;
    final days = args.whole('days', min: 1, max: 7) ?? 5;
    final asked = args['meals'];
    final meals = asked is List && asked.isNotEmpty
        ? [..._meals.where(asked.contains)]
        : _meals;
    if (meals.isEmpty) {
      throw const FormatException('meals can be breakfast, lunch and dinner');
    }
    final result = BudgetPlanner(BudgetRequest(
      budgetCents: (budget * 100).round(),
      days: days,
      meals: meals,
      minProteinPerDay:
          args.whole('min_protein_grams_per_day', min: 0, max: 300) ?? 0,
      rules: _state.rules,
      pantryFoods: _state.pantryFoods,
    )).plan();
    return switch (result) {
      NoBudgetPlan(:final reason) => ToolOutcome(
          data: {
            'budget_usd': budget,
            'no_plan_because': reason,
            'instruction': 'Tell the student this. Do not change a limit '
                'without asking',
          },
          summary: 'No grocery plan meets every limit',
        ),
      final BudgetPlan plan => ToolOutcome(
          data: {
            'budget_usd': budget,
            'store_total_usd': plan.checkoutCents / 100,
            'days': days,
            'meal_count': plan.dishes.length,
            'average_protein_grams': plan.proteinPerDay(days).round(),
            'note': 'Whole packages at estimated prices. The screen shows the '
                'grocery list, so do not repeat it',
            'dishes': {for (final d in plan.dishes) d.recipe.name}.toList(),
            'groceries': [
              for (final g in plan.groceries)
                {'name': g.label, 'cost_usd': g.cents / 100},
            ],
          },
          summary: 'Planned ${plan.dishes.length} meals from whole packages',
          recipes: {for (final d in plan.dishes) d.recipe}.toList(),
          groceries: plan,
        ),
    };
  }

  // ---- Changes, which wait for the student ----

  ToolOutcome _proposeAddClass(ToolArgs args) {
    final label = args.text('label', max: 40);
    final day = args.day;
    final start = args.hour('start_hour');
    final end = args.hour('end_hour');
    if (day == null) throw const FormatException('Ask which day it meets');
    if (start == null || end == null || end <= start) {
      throw const FormatException('end_hour must be after start_hour');
    }
    final building = args.building('building');
    final clash = _state.classDuring(day, start, end);
    if (clash != null) {
      throw FormatException(
          'Overlaps ${clash.label}, ${formatMinute(clash.start)}-'
          '${formatMinute(clash.end)} on ${WeekPlan.dayNames[day]}');
    }
    return _proposal(
      'Add $label on ${WeekPlan.dayNames[day]}, '
      '${formatHour(start)}-${formatHour(end)}, ${building.label}',
      () => _state.addClass(ClassBlock(
        id: 'agent-${_state.now().microsecondsSinceEpoch}',
        label: label,
        day: day,
        startHour: start,
        endHour: end,
        location: building,
      )),
    );
  }

  ToolOutcome _proposeRemoveClass(ToolArgs args) {
    final label = args.text('label', max: 40).toLowerCase();
    final day = args.day;
    final found = [
      for (final c in _state.classes)
        if (c.label.toLowerCase() == label && (day == null || c.day == day)) c,
    ];
    if (found.isEmpty) {
      final labels = {for (final c in _state.classes) c.label};
      throw FormatException(labels.isEmpty
          ? 'The schedule has no classes'
          : 'No such class. The schedule has ${labels.join(', ')}');
    }
    final days = [for (final c in found) WeekPlan.dayNames[c.day]];
    return _proposal(
      'Remove ${found.first.label} on ${days.join(' and ')}',
      () => _state.removeClasses(found),
    );
  }

  ToolOutcome _proposeLogMeal(ToolArgs args) {
    final name = args.text('name');
    final paid = args.number('cost_usd');
    final usual = args.number('usual_cost_usd');
    if (paid == null || paid > 500 || (usual ?? 0) > 500) {
      throw const FormatException('Ask the student what the meal cost');
    }
    final dining = args['dining_dollars'] == true;
    return _proposal(
      'Log $name for \$${paid.toStringAsFixed(2)}'
      '${dining ? ' in dining dollars' : ''}',
      () => _state.logMeal(MealLog(
        id: 'agent-${_state.now().microsecondsSinceEpoch}',
        name: name,
        cents: (paid * 100).round(),
        usualCents: usual == null ? null : (usual * 100).round(),
        diningDollars: dining,
        at: _state.now(),
        recipeId: _recipeNamed(name)?.id,
      )),
    );
  }

  ToolOutcome _proposePlanMeal(ToolArgs args) {
    final recipe = _closestRecipe(args.text('recipe', max: 80));
    final day = args.day;
    final meal = args.text('meal').toLowerCase();
    if (day == null) throw const FormatException('Ask which day');
    if (_state.rules.conflict(recipe) case final problem?) {
      throw FormatException('${recipe.name} does not fit the profile: '
          '$problem');
    }
    final slots = _state.slotsFor(recipe);
    final slot = slots
        .where((s) => s.day == day && s.meal.toLowerCase() == meal)
        .firstOrNull;
    if (slot == null) {
      throw FormatException(slots.isEmpty
          ? 'No free time this week is long enough for ${recipe.name}'
          : '${recipe.name} does not fit ${WeekPlan.dayNames[day]} $meal. It '
              'fits ${[
              for (final s in slots.take(_maxResults)) _slotName(s.day, s.meal),
            ].join(', ')}');
    }
    return _proposal(
      'Plan ${recipe.name} for ${_slotName(day, slot.meal)}, every week',
      () => _state
          .pickMeal(MealPick(day: day, meal: slot.meal, recipeId: recipe.id)),
    );
  }

  static String _slotName(int day, String meal) =>
      '${WeekPlan.longDayNames[day]} ${meal.toLowerCase()}';

  ToolOutcome _proposeGroceryItems(ToolArgs args) {
    final recipe = _closestRecipe(args.text('recipe', max: 80));
    final items = shoppingFor(PantryMatch(recipe, _state.pantry).missing);
    if (items.isEmpty) {
      throw FormatException(
          'Everything ${recipe.name} needs is in the pantry already');
    }
    return _proposal(
      'Add to your grocery list for ${recipe.name}: '
      '${items.map((i) => i.label).join(', ')}',
      () => _state.addToShopping(items),
    );
  }

  ToolOutcome _proposeGoal(ToolArgs args) {
    final goal = MealGoal.values.asNameMap()[args['goal']];
    if (goal == null) throw const FormatException('Unknown goal');
    return _proposal(
        'Change your meal goal to ${goal.label}', () => _state.setGoal(goal));
  }

  static ToolOutcome _proposal(String description, void Function() apply) =>
      ToolOutcome(
        data: {
          'status': 'waiting for the student to confirm on screen',
          'proposal': description,
        },
        summary: 'Prepared a change for you to confirm',
        action: ProposedAction(description: description, apply: apply),
      );

  /// True when every word of [query] appears in [text].
  static bool _matches(Object? query, String text) {
    if (query is! String) return true;
    final haystack = text.toLowerCase();
    return query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every((word) => haystack.contains(word));
  }

  static String _count(int n, String one, String many) =>
      '$n ${n == 1 ? one : many}';
}
