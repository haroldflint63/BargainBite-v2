import 'dart:math';

import 'package:collection/collection.dart';

import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/recipes.dart';
import '../data/student_data.dart';

/// One planned meal: either cooked in the dorm or bought on campus.
sealed class MealSlot {
  const MealSlot({
    required this.minute,
    required this.mealName,
    this.nextClass,
  });

  /// Minutes after midnight.
  final int minute;
  final String mealName;
  final ClassBlock? nextClass;

  String get title;
  double get cost;

  int get hour => minute ~/ 60;

  int? get minutesToNextClass {
    final next = nextClass;
    return next == null ? null : next.start - minute;
  }
}

class DormMeal extends MealSlot {
  const DormMeal({
    required super.minute,
    required super.mealName,
    super.nextClass,
    required this.recipe,
    this.picked = false,
  });

  final Recipe recipe;

  /// Whether the student chose it. The planner chose the others.
  final bool picked;

  @override
  String get title => recipe.name;

  @override
  double get cost => recipe.estimatedCost ?? 0;
}

class CampusMeal extends MealSlot {
  const CampusMeal({
    required super.minute,
    required super.mealName,
    super.nextClass,
    required this.venue,
    required this.walkMinutes,
  });

  final CsunVenue venue;
  final int walkMinutes;

  @override
  String get title => venue.name;

  @override
  double get cost => venue.avgPrice;
}

/// Seven days of meals, Monday first, with the totals the screens show.
class WeekPlan {
  const WeekPlan(this.days, {this.unplaced = const []});

  static const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const longDayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  final List<List<MealSlot>> days;

  /// Recipes the student chose that no longer fit the profile or the classes.
  final List<MealPick> unplaced;

  Iterable<MealSlot> get meals => days.expand((day) => day);
  Iterable<DormMeal> get dormMeals => meals.whereType<DormMeal>();
  Iterable<CampusMeal> get campusMeals => meals.whereType<CampusMeal>();

  double get diningDollarCost => campusMeals
      .where((m) => m.venue.acceptsDiningDollars)
      .fold(0, (total, m) => total + m.cost);

  double get totalCost => meals.fold(0, (total, m) => total + m.cost);

  double get cashCost => totalCost - diningDollarCost;

  /// The next planned meal after [now], and its day (0 = Monday).
  ({int day, MealSlot meal})? nextMeal(DateTime now) {
    final today = now.weekday - 1;
    for (var offset = 0; offset <= 7; offset++) {
      final day = (today + offset) % 7;
      for (final meal in days[day]) {
        if (offset > 0 || meal.minute > now.hour * 60 + now.minute) {
          return (day: day, meal: meal);
        }
      }
    }
    return null;
  }

  /// Whether this week's dining-dollar meals fit [balance], in one sentence.
  String diningPacing(double balance) {
    final spend = '\$${diningDollarCost.toStringAsFixed(2)}';
    final left = balance - diningDollarCost;
    final amount = '\$${left.abs().toStringAsFixed(2)}';
    return left >= 0
        ? 'This week uses $spend in dining dollars and leaves $amount.'
        : 'This week needs $spend in dining dollars, $amount more than you have.';
  }

  /// Planned visits per venue, most visited first.
  List<MapEntry<CsunVenue, int>> get venueVisits {
    final counts = <CsunVenue, int>{};
    for (final meal in campusMeals) {
      counts.update(meal.venue, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  String toText() => [
        for (var d = 0; d < days.length; d++) ...[
          dayNames[d],
          for (final meal in days[d])
            '  ${formatMinute(meal.minute)} ${meal.mealName}: ${switch (meal) {
              DormMeal() => 'cook ${meal.title} in the dorm',
              CampusMeal() => 'eat at ${meal.title}',
            }}',
        ],
      ].join('\n');
}

/// The start of a meal in the free time [gap].
typedef _Start = ({String meal, int minute, _Gap gap});

/// Gives each day a breakfast, a lunch and a dinner where the student's
/// classes leave time for them.
///
/// Pure logic with no Flutter dependencies beyond the data models, so the
/// rules can be tested without building a screen.
class WeekPlanner {
  WeekPlanner({
    required this.classes,
    required this.goal,
    required this.preferDorm,
    this.rules = const FoodRules(),
    this.picks = const [],
  });

  static const _dayStart = 7 * 60;
  static const _dayEnd = 22 * 60;
  static const _snack = 'Snack';

  /// When each meal starts if no class is in the way, and how far it may move,
  /// in minutes after midnight. The snack is last because it goes between the
  /// others.
  static const _mealTimes = [
    (name: 'Breakfast', from: 7 * 60, best: 8 * 60, to: 10 * 60),
    (name: 'Lunch', from: 10 * 60 + 30, best: 12 * 60, to: 15 * 60 + 30),
    (name: 'Dinner', from: 16 * 60 + 30, best: 18 * 60, to: 21 * 60),
    (name: _snack, from: 14 * 60, best: 15 * 60, to: 17 * 60),
  ];
  static const _betweenMeals = 2 * 60;

  /// The break between back-to-back classes is not a meal.
  static const _shortestMeal = 20;

  /// Time to walk home, eat and clean up around cooking before a class.
  static const _aroundCooking = 60;

  /// A student who is free this long is at home, and can start sooner to have
  /// time to cook.
  static const _atHome = 4 * 60;
  static const _cookingAtHome = 30;
  static const _minutesToEat = 10;

  final List<ClassBlock> classes;
  final MealGoal goal;
  final bool preferDorm;

  /// Limits on equipment, diet and allergens. A meal never breaks them.
  final FoodRules rules;

  /// Recipes the student chose for a meal. They come before the planner's own.
  final List<MealPick> picks;

  final _timesCooked = <String, int>{};
  final _unplaced = <MealPick>[];

  WeekPlan plan() {
    _timesCooked.clear();
    _unplaced
      ..clear()
      ..addAll(picks);
    final days = List.generate(7, _planDay);
    return WeekPlan(days, unplaced: [..._unplaced]);
  }

  /// The meals of the week that [recipe] suits and leaves time for, and what
  /// is planned there now.
  List<({int day, String meal, int minute, MealSlot? now})> slotsFor(
      Recipe recipe) {
    final planned = plan().days;
    return [
      for (final (day, meals) in planned.indexed)
        for (final start in _startsOn(day))
          if (_fits(recipe, start.meal, _minutesToCook(start)))
            (
              day: day,
              meal: start.meal,
              minute: start.minute,
              now: meals.where((m) => m.mealName == start.meal).firstOrNull,
            ),
    ];
  }

  List<MealSlot> _planDay(int day) {
    final meals = <MealSlot>[];
    for (final start in _startsOn(day)) {
      final pick = _takePick(day, start);
      // Snacks are planned only when the student asks for one.
      if (pick == null && start.meal == _snack) continue;
      meals.add(_mealAt(start, pick));
    }
    return meals;
  }

  /// When the meals of the day start, in order.
  List<_Start> _startsOn(int day) {
    final gaps = _gapsOn(day).toList();
    final starts = <_Start>[];
    for (final (:name, :from, :best, :to) in _mealTimes) {
      var (first, last) = (from, to);
      for (final other in starts) {
        if (other.minute < best) {
          first = max(first, other.minute + _betweenMeals);
        } else {
          last = min(last, other.minute - _betweenMeals);
        }
      }
      final options = [
        for (final gap in gaps)
          if (gap.startNear(best, first, last) case final minute?)
            (meal: name, minute: minute, gap: gap),
      ];
      // The usual time, unless a class would cut the meal short.
      final start = minBy(
          options,
          (o) =>
              (o.minute - best).abs() +
              (o.gap.minutesLeft(o.minute) < _aroundCooking ? _dayEnd : 0));
      if (start != null) starts.add(start);
    }
    return starts..sort((a, b) => a.minute.compareTo(b.minute));
  }

  Iterable<_Gap> _gapsOn(int day) sync* {
    final today = classes.where((c) => c.day == day).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    var cursor = _dayStart;
    ClassBlock? previous;
    for (final next in today) {
      if (next.start - cursor >= _shortestMeal) {
        yield _Gap(cursor, next.start, before: previous, after: next);
      }
      if (next.end > cursor) {
        cursor = next.end;
        previous = next;
      }
    }
    if (_dayEnd - cursor >= _shortestMeal) {
      yield _Gap(cursor, _dayEnd, before: previous);
    }
  }

  /// The longest a recipe may take, or null when no class follows.
  static int? _minutesToCook(_Start start) => start.gap.after == null
      ? null
      : max(0, start.gap.minutesLeft(start.minute) - _aroundCooking);

  MealSlot _mealAt(_Start start, Recipe? pick) {
    final (:meal, :minute, :gap) = start;
    final recipe =
        pick ?? (preferDorm ? _pickRecipe(meal, _minutesToCook(start)) : null);
    if (recipe != null) {
      _timesCooked.update(recipe.id, (n) => n + 1, ifAbsent: () => 1);
      return DormMeal(
        minute: minute,
        mealName: meal,
        nextClass: gap.after,
        recipe: recipe,
        picked: pick != null,
      );
    }

    final beside = gap.after ?? gap.before;
    final near = beside == null || beside.online ? null : beside.location;
    final venue = _pickVenue(minute ~/ 60, near, meal, gap.minutesLeft(minute));
    return CampusMeal(
      minute: minute,
      mealName: meal,
      nextClass: gap.after,
      venue: venue,
      walkMinutes: near == null ? 0 : venue.walkFrom(near),
    );
  }

  /// The student's recipe for this meal. It is left out when the profile or
  /// the classes have changed and it no longer fits.
  Recipe? _takePick(int day, _Start start) {
    final index =
        _unplaced.indexWhere((p) => p.day == day && p.meal == start.meal);
    if (index < 0) return null;
    final recipe = SampleRecipes.byId(_unplaced[index].recipeId);
    if (recipe == null || !_fits(recipe, start.meal, _minutesToCook(start))) {
      return null;
    }
    _unplaced.removeAt(index);
    return recipe;
  }

  bool _fits(Recipe r, String mealName, int? minutesAvailable) =>
      r.meals.contains(mealName.toLowerCase()) &&
      rules.allows(r) &&
      (minutesAvailable == null || _minutesNeeded(r) <= minutesAvailable);

  /// The best recipe for the goal that has been planned the fewest times, or
  /// null when none fits the student's rules and the time available.
  Recipe? _pickRecipe(String mealName, int? minutesAvailable) {
    final options =
        SampleRecipes.all.where((r) => _fits(r, mealName, minutesAvailable));
    if (options.isEmpty) return null;
    return options.reduce((best, r) => _compare(r, best) < 0 ? r : best);
  }

  /// Food that chills for hours is made the night before.
  static int _minutesNeeded(Recipe r) =>
      (r.minutes ?? 0) +
      ((r.passiveMinutes ?? 0) >= 240 ? 0 : r.passiveMinutes ?? 0);

  int _compare(Recipe a, Recipe b) {
    final repeats = (_timesCooked[a.id] ?? 0) - (_timesCooked[b.id] ?? 0);
    return repeats != 0 ? repeats : _score(b).compareTo(_score(a));
  }

  double _score(Recipe r) {
    final cost = r.estimatedCost ?? 0;
    final protein = r.proteinGrams ?? 0;
    return switch (goal) {
      MealGoal.cheapest => -cost,
      MealGoal.highProtein => protein.toDouble(),
      // One dollar weighs the same as 5 minutes or 10 grams of protein.
      MealGoal.balanced => protein / 10 - cost - _minutesNeeded(r) / 5,
    };
  }

  CsunVenue _pickVenue(
    int hour,
    CampusBuilding? near,
    String mealName,
    int minutesFree,
  ) {
    double score(CsunVenue v) {
      var score = 0.0;
      if (near != null) score -= v.walkFrom(near) * 3;
      if (minutesFree < v.minutesToServe + _minutesToEat) score -= 30;
      if (goal == MealGoal.cheapest) score -= v.avgPrice;
      final wanted = switch (mealName) {
        'Breakfast' => 'coffee',
        _snack => 'snack',
        _ => 'protein',
      };
      if (v.tags.contains(wanted)) score += 10;
      return score;
    }

    final open = CsunDining.openAt(hour);
    final options = open.isEmpty ? CsunDining.venues : open;
    return options.reduce((best, v) => score(v) > score(best) ? v : best);
  }
}

/// Free time between [start] and [end], with the classes on either side.
class _Gap {
  const _Gap(this.start, this.end, {this.before, this.after});

  final int start;
  final int end;
  final ClassBlock? before;
  final ClassBlock? after;

  int minutesLeft(int minute) => end - minute;

  /// The time closest to [best] to start a meal between [first] and [last],
  /// or null when none of that is free.
  int? startNear(int best, int first, int last) {
    final earliest = max(start, first);
    final latest = min(last, end - WeekPlanner._shortestMeal);
    if (earliest > latest) return null;
    // Leaves time to eat, and to cook for a student who is at home.
    final beforeClass = after == null
        ? 0
        : WeekPlanner._aroundCooking +
            (end - start >= WeekPlanner._atHome
                ? WeekPlanner._cookingAtHome
                : 0);
    return best.clamp(earliest, max(earliest, min(latest, end - beforeClass)));
  }
}
