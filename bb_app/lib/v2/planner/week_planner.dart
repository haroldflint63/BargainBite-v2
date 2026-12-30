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
  });

  final Recipe recipe;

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
  const WeekPlan(this.days);

  static const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final List<List<MealSlot>> days;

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

/// Finds the free time around a student's classes and puts a meal in it.
///
/// Pure logic with no Flutter dependencies beyond the data models, so the
/// rules can be tested without building a screen.
class WeekPlanner {
  WeekPlanner({
    required this.classes,
    required this.goal,
    required this.preferDorm,
    this.rules = const FoodRules(),
  });

  static const _dayStart = 7 * 60;
  static const _dayEnd = 22 * 60;

  /// The break between back-to-back classes is not a meal.
  static const _shortestMeal = 20;

  /// Gaps this long get a second meal.
  static const _longGap = 5 * 60;
  static const _secondMealDelay = 3 * 60;

  /// Time to walk home, eat and clean up around cooking next to a class.
  static const _aroundCooking = 60;
  static const _relaxedGap = 4 * 60;
  static const _minutesToEat = 10;

  final List<ClassBlock> classes;
  final MealGoal goal;
  final bool preferDorm;

  /// Limits on equipment, diet and allergens. A meal never breaks them.
  final FoodRules rules;

  final _timesCooked = <String, int>{};

  WeekPlan plan() {
    _timesCooked.clear();
    return WeekPlan(List.generate(7, _planDay));
  }

  List<MealSlot> _planDay(int day) {
    final meals = <MealSlot>[];
    for (final gap in _gapsOn(day)) {
      // Meals start on the hour when the gap does.
      final middle = gap.start + gap.minutes ~/ 120 * 60;
      meals.add(_mealAt(middle, gap));
      final second = middle + _secondMealDelay;
      if (gap.minutes >= _longGap && second < gap.end) {
        meals.add(_mealAt(second, gap));
      }
    }
    return meals;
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

  MealSlot _mealAt(int minute, _Gap gap) {
    final mealName = _mealNameAt(minute ~/ 60);
    final minutesFree = gap.minutesFreeAround(minute);

    if (preferDorm) {
      final timeToCook = gap.minutes >= _relaxedGap || minutesFree == null
          ? null
          : minutesFree - _aroundCooking;
      final recipe = _pickRecipe(mealName, timeToCook);
      if (recipe != null) {
        return DormMeal(
          minute: minute,
          mealName: mealName,
          nextClass: gap.after,
          recipe: recipe,
        );
      }
    }

    final beside = gap.after ?? gap.before;
    final near = beside == null || beside.online ? null : beside.location;
    final venue = _pickVenue(minute ~/ 60, near, mealName, minutesFree);
    return CampusMeal(
      minute: minute,
      mealName: mealName,
      nextClass: gap.after,
      venue: venue,
      walkMinutes: near == null ? 0 : venue.walkFrom(near),
    );
  }

  static String _mealNameAt(int hour) => switch (hour) {
        < 10 => 'Breakfast',
        < 15 => 'Lunch',
        < 17 => 'Snack',
        _ => 'Dinner',
      };

  /// The best recipe for the goal that has been planned the fewest times, or
  /// null when none fits the student's rules and the time available.
  Recipe? _pickRecipe(String mealName, int? minutesAvailable) {
    final options = SampleRecipes.all.where((r) =>
        r.meals.contains(mealName.toLowerCase()) &&
        rules.allows(r) &&
        (minutesAvailable == null || _minutesNeeded(r) <= minutesAvailable));
    if (options.isEmpty) return null;
    final best = options.reduce((best, r) => _compare(r, best) < 0 ? r : best);
    _timesCooked.update(best.id, (n) => n + 1, ifAbsent: () => 1);
    return best;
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
    int? minutesFree,
  ) {
    double score(CsunVenue v) {
      var score = 0.0;
      if (near != null) score -= v.walkFrom(near) * 3;
      if (minutesFree != null &&
          minutesFree < v.minutesToServe + _minutesToEat) {
        score -= 30;
      }
      if (goal == MealGoal.cheapest) score -= v.avgPrice;
      final wanted = switch (mealName) {
        'Breakfast' => 'coffee',
        'Snack' => 'snack',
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

  int get minutes => end - start;

  /// Time to the nearer class, or null with no class that day.
  int? minutesFreeAround(int minute) {
    final sinceLast = before == null ? null : minute - before!.end;
    final untilNext = after == null ? null : after!.start - minute;
    if (sinceLast == null || sinceLast == 0) return untilNext ?? sinceLast;
    if (untilNext == null) return sinceLast;
    return sinceLast < untilNext ? sinceLast : untilNext;
  }
}
