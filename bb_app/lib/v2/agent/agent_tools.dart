import '../data/bb_state.dart';
import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/recipes.dart';
import '../data/sample_data.dart';
import '../planner/week_planner.dart';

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
    this.action,
  });

  final Map<String, dynamic> data;
  final String summary;
  final List<Deal> meals;
  final ProposedAction? action;
}

/// Runs the tools declared in `api/_agent.mjs` against the app's own data.
///
/// The model chooses a tool and its arguments. Everything it can state as fact
/// comes from here. Money fields end in `_usd` so [verifiedAmounts] can find
/// them.
class AgentTools {
  AgentTools(this._state, {DateTime Function()? clock})
      : _now = clock ?? DateTime.now;

  final BBAppState _state;
  final DateTime Function() _now;

  static const _maxResults = 5;

  static const names = {
    'search_meals',
    'find_open_venues',
    'get_week_plan',
    'get_forecast',
    'search_recipes',
    'propose_add_class',
    'propose_goal',
  };

  /// Never throws for bad arguments: the error goes back to the model, which
  /// can correct itself.
  ToolOutcome run(String name, Map<String, dynamic> args) {
    try {
      return switch (name) {
        'search_meals' => _searchMeals(args),
        'find_open_venues' => _findOpenVenues(args),
        'get_week_plan' => _weekPlan(args),
        'get_forecast' => _getForecast(args),
        'search_recipes' => _searchRecipes(args),
        'propose_add_class' => _proposeAddClass(args),
        'propose_goal' => _proposeGoal(args),
        _ => throw FormatException('Unknown tool $name'),
      };
    } on FormatException catch (e) {
      return ToolOutcome(
        data: {'error': e.message},
        summary: 'Needed different details',
      );
    }
  }

  ToolOutcome _searchMeals(Map<String, dynamic> args) {
    final maxPrice = _number(args, 'max_price_usd');
    final minProtein = _number(args, 'min_protein_grams');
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
        'note': SampleData.notice,
        'meals': [
          for (final d in top)
            {
              'name': d.name,
              'store': d.store.name,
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

  ToolOutcome _findOpenVenues(Map<String, dynamic> args) {
    final hour = _hour(args, 'hour') ?? _now().hour;
    final near =
        args['near'] == null ? null : _building(args['near'], field: 'near');
    final open = CsunDining.openAt(hour);
    if (near != null) {
      open.sort((a, b) => a.walkFrom(near).compareTo(b.walkFrom(near)));
    }
    return ToolOutcome(
      data: {
        'hour_checked': formatHour(hour),
        'note':
            'Hours and prices are planning estimates, not published by CSUN',
        'venues': [
          for (final v in open.take(_maxResults))
            {
              'name': v.name,
              'kind': v.kind,
              'building': v.location.label,
              'closes': formatHour(v.closeHour),
              'average_price_usd': v.avgPrice,
              if (near != null) 'walk_minutes': v.walkFrom(near),
            },
        ],
      },
      summary: 'Checked venues at ${formatHour(hour)}: ${open.length} open',
    );
  }

  ToolOutcome _weekPlan(Map<String, dynamic> args) {
    final plan = _state.weekPlan;
    final only = _day(args, required: false);
    return ToolOutcome(
      data: {
        'today': WeekPlan.dayNames[_now().weekday - 1],
        'time_now': formatHour(_now().hour),
        'goal': _state.goal.name,
        'week_total_usd': plan.totalCost,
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

  ToolOutcome _getForecast(Map<String, dynamic> args) {
    final hour = _hour(args, 'hour');
    final forecast = _state.forecast;
    if (forecast == null) {
      return const ToolOutcome(
        data: {'error': 'The forecast is unavailable right now'},
        summary: 'Could not get the forecast',
      );
    }
    return ToolOutcome(
      data: {
        'now': '${forecast.temperature}F, ${forecast.condition}',
        'hours': [
          for (final h in forecast.hours)
            if (hour == null ? h.hour >= _now().hour : h.hour == hour)
              {
                'time': formatHour(h.hour),
                'temperature_f': h.temperature,
                'rain_chance_percent': h.rainChance,
              },
        ],
      },
      summary: 'Checked the campus forecast',
    );
  }

  ToolOutcome _searchRecipes(Map<String, dynamic> args) {
    final maxMinutes = _number(args, 'max_minutes');
    final maxCost = _number(args, 'max_cost_usd');
    final found = SampleRecipes.all
        .where((r) =>
            _state.rules.allows(r) &&
            _matches(args['query'],
                '${r.name} ${r.tags.join(' ')} ${r.ingredients.join(' ')}') &&
            (maxMinutes == null || (r.totalMinutes ?? 9999) <= maxMinutes) &&
            (maxCost == null || (r.estimatedCost ?? 9999) <= maxCost))
        .toList()
      ..sort((a, b) => a.estimatedCost!.compareTo(b.estimatedCost!));
    return ToolOutcome(
      data: {
        'total_matches': found.length,
        'recipes': [
          for (final r in found.take(_maxResults))
            {
              'name': r.name,
              'minutes': r.totalMinutes,
              'equipment': r.equipmentLabels,
              'cost_usd': r.estimatedCost,
              'protein_grams': r.proteinGrams,
              'ingredients': r.ingredients,
            },
        ],
      },
      summary: 'Searched recipes: ${_count(found.length, 'match', 'matches')}',
    );
  }

  ToolOutcome _proposeAddClass(Map<String, dynamic> args) {
    final label = args['label'];
    if (label is! String || label.trim().isEmpty || label.length > 40) {
      throw const FormatException('label must be a short class name');
    }
    final day = _day(args, required: true)!;
    final start = _hour(args, 'start_hour');
    final end = _hour(args, 'end_hour');
    if (start == null || end == null || end <= start) {
      throw const FormatException('end_hour must be after start_hour');
    }
    final building = _building(args['building'], field: 'building');
    final clash = _state.classDuring(day, start, end);
    if (clash != null) {
      throw FormatException(
          'Overlaps ${clash.label}, ${formatMinute(clash.start)}-'
          '${formatMinute(clash.end)} on ${WeekPlan.dayNames[day]}');
    }
    final description = 'Add ${label.trim()} on ${WeekPlan.dayNames[day]}, '
        '${formatHour(start)}-${formatHour(end)}, ${building.label}';
    return _proposal(
      description,
      () => _state.addClass(ClassBlock(
        id: 'agent-${_now().microsecondsSinceEpoch}',
        label: label.trim(),
        day: day,
        startHour: start,
        endHour: end,
        location: building,
      )),
    );
  }

  ToolOutcome _proposeGoal(Map<String, dynamic> args) {
    final goal =
        MealGoal.values.where((g) => g.name == args['goal']).firstOrNull;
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

  // ---- Arguments ----

  static double? _number(Map<String, dynamic> args, String field) {
    final value = args[field];
    if (value == null) return null;
    final parsed =
        value is num ? value.toDouble() : double.tryParse(value.toString());
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      throw FormatException('$field must be a positive number');
    }
    return parsed;
  }

  static int? _hour(Map<String, dynamic> args, String field) {
    final value = _number(args, field);
    if (value == null) return null;
    if (value > 24 || value != value.roundToDouble()) {
      throw FormatException('$field must be a whole hour from 0 to 24');
    }
    return value.toInt();
  }

  static int? _day(Map<String, dynamic> args, {required bool required}) {
    final value = _number(args, 'day');
    if (value == null && !required) return null;
    if (value == null ||
        value >= WeekPlan.dayNames.length ||
        value != value.roundToDouble()) {
      throw const FormatException('day must be from 0 (Monday) to 6 (Sunday)');
    }
    return value.toInt();
  }

  static CampusBuilding _building(Object? value, {required String field}) =>
      CampusBuilding.values.where((b) => b.name == value).firstOrNull ??
      (throw FormatException('$field is not a known campus building'));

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
