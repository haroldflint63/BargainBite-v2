import '../data/csun_data.dart';
import '../data/models.dart';
import '../data/recipes.dart';

/// One planned meal: either cooked in the dorm or bought on campus.
sealed class MealSlot {
  const MealSlot({
    required this.hour,
    required this.mealName,
    this.nextClass,
  });

  final int hour;
  final String mealName;
  final ClassBlock? nextClass;

  String get title;
  double get cost;

  int? get minutesToNextClass {
    final next = nextClass;
    return next == null ? null : (next.startHour - hour) * 60;
  }
}

class DormMeal extends MealSlot {
  const DormMeal({
    required super.hour,
    required super.mealName,
    super.nextClass,
    required this.recipe,
  });

  final Recipe recipe;

  @override
  String get title => recipe.name;

  @override
  double get cost => recipe.estimatedCost;
}

class CampusMeal extends MealSlot {
  const CampusMeal({
    required super.hour,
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
        if (offset > 0 || meal.hour > now.hour) return (day: day, meal: meal);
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
            '  ${meal.hour}:00 ${meal.mealName}: ${switch (meal) {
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
  const WeekPlanner({
    required this.classes,
    required this.goal,
    required this.preferDorm,
  });

  static const _dayStart = 7;
  static const _dayEnd = 22;

  /// Gaps this long get a second meal.
  static const _longGapHours = 5;
  static const _secondMealDelayHours = 3;

  /// Cooking needs this much time next to a class, or a gap of
  /// [_relaxedGapHours].
  static const _minutesToCook = 75;
  static const _relaxedGapHours = 4;
  static const _minutesToEat = 10;

  final List<ClassBlock> classes;
  final MealGoal goal;
  final bool preferDorm;

  WeekPlan plan() => WeekPlan(List.generate(7, _planDay));

  List<MealSlot> _planDay(int day) {
    final meals = <MealSlot>[];
    for (final gap in _gapsOn(day)) {
      final middle = gap.start + gap.hours ~/ 2;
      meals.add(_mealAt(middle, gap));
      final second = middle + _secondMealDelayHours;
      if (gap.hours >= _longGapHours && second < gap.end) {
        meals.add(_mealAt(second, gap));
      }
    }
    return meals;
  }

  Iterable<_Gap> _gapsOn(int day) sync* {
    final today = classes.where((c) => c.day == day).toList()
      ..sort((a, b) => a.startHour.compareTo(b.startHour));
    var cursor = _dayStart;
    ClassBlock? previous;
    for (final next in today) {
      if (next.startHour > cursor) {
        yield _Gap(cursor, next.startHour, before: previous, after: next);
      }
      if (next.endHour > cursor) {
        cursor = next.endHour;
        previous = next;
      }
    }
    if (_dayEnd > cursor) yield _Gap(cursor, _dayEnd, before: previous);
  }

  MealSlot _mealAt(int hour, _Gap gap) {
    final mealName = _mealNameAt(hour);
    final minutesFree = gap.minutesFreeAround(hour);

    final hasTimeToCook = gap.hours >= _relaxedGapHours ||
        minutesFree == null ||
        minutesFree >= _minutesToCook;
    if (preferDorm && hasTimeToCook) {
      return DormMeal(
        hour: hour,
        mealName: mealName,
        nextClass: gap.after,
        recipe: _pickRecipe(mealName),
      );
    }

    final near = (gap.after ?? gap.before)?.location;
    final venue = _pickVenue(hour, near, mealName, minutesFree);
    return CampusMeal(
      hour: hour,
      mealName: mealName,
      nextClass: gap.after,
      venue: venue,
      walkMinutes: near == null ? 0 : walkMinutes(venue.location, near),
    );
  }

  static String _mealNameAt(int hour) => switch (hour) {
        < 10 => 'Breakfast',
        < 15 => 'Lunch',
        < 17 => 'Snack',
        _ => 'Dinner',
      };

  /// Best recipe for the goal, from those tagged for this meal if any are.
  Recipe _pickRecipe(String mealName) {
    final dorm = SampleRecipes.all.where((r) => r.dormFriendly).toList();
    final tagged =
        dorm.where((r) => r.tags.contains(mealName.toLowerCase())).toList();
    final options = tagged.isEmpty ? dorm : tagged;
    return options.reduce((best, r) => _compareRecipes(r, best) < 0 ? r : best);
  }

  int _compareRecipes(Recipe a, Recipe b) => switch (goal) {
        MealGoal.cheapest => a.estimatedCost.compareTo(b.estimatedCost),
        MealGoal.highProtein => b.proteinGrams.compareTo(a.proteinGrams),
        MealGoal.balanced => a.minutes.compareTo(b.minutes),
      };

  CsunVenue _pickVenue(
    int hour,
    CampusBuilding? near,
    String mealName,
    int? minutesFree,
  ) {
    int score(CsunVenue v) {
      var score = 0;
      if (near != null) score -= walkMinutes(v.location, near) * 3;
      if (minutesFree != null &&
          minutesFree < v.minutesToServe + _minutesToEat) {
        score -= 30;
      }
      if (mealName == 'Breakfast' && v.tags.contains('coffee')) score += 10;
      if (mealName == 'Dinner' && v.tags.contains('protein')) score += 8;
      if (mealName == 'Snack' && v.minutesToServe <= 10) score += 12;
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

  int get hours => end - start;

  /// Minutes from [hour] to the nearer class, or null with no class that day.
  int? minutesFreeAround(int hour) {
    final sinceLast = before == null ? null : (hour - before!.endHour) * 60;
    final untilNext = after == null ? null : (after!.startHour - hour) * 60;
    if (sinceLast == null) return untilNext;
    if (untilNext == null) return sinceLast;
    return sinceLast < untilNext ? sinceLast : untilNext;
  }
}
