import 'package:collection/collection.dart';

import 'student_data.dart';

/// How the spending chart groups meals, and how far back it goes.
enum SpendingPeriod {
  day('Days', 'day', 14),
  week('Weeks', 'week', 8),
  month('Months', 'month', 6);

  const SpendingPeriod(this.label, this.noun, this.count);

  final String label;
  final String noun;
  final int count;

  /// When the period that holds [day] started, or the one [back] before it.
  DateTime start(DateTime day, [int back = 0]) => switch (this) {
        SpendingPeriod.day => DateTime(day.year, day.month, day.day - back),
        SpendingPeriod.week =>
          DateTime(day.year, day.month, day.day - (day.weekday - 1) - 7 * back),
        SpendingPeriod.month => DateTime(day.year, day.month - back),
      };
}

typedef PlaceSpending = ({String place, int cents, int meals});

/// What the logged meals add up to. Amounts are in cents.
class Spending {
  Spending(this.meals, this.now);

  final List<MealLog> meals;
  final DateTime now;

  static const _historyDays = 28;
  static const _fewestDays = 7;

  static int total(Iterable<MealLog> meals) =>
      meals.fold(0, (sum, m) => sum + m.cents);

  List<MealLog> _between(DateTime from, DateTime to) => [
        for (final m in meals)
          if (!m.at.isBefore(from) && m.at.isBefore(to)) m,
      ];

  /// The meals that the chart for [period] covers.
  List<MealLog> shown(SpendingPeriod period) =>
      _between(period.start(now, period.count - 1), period.start(now, -1));

  /// Oldest first, with zero for a period without meals.
  List<({DateTime start, int cents})> by(SpendingPeriod period) => [
        for (var back = period.count - 1; back >= 0; back--)
          (
            start: period.start(now, back),
            cents: total(
                _between(period.start(now, back), period.start(now, back - 1))),
          ),
      ];

  int? averageMeal(SpendingPeriod period) {
    final meals = shown(period);
    return meals.isEmpty ? null : (total(meals) / meals.length).round();
  }

  /// Highest first.
  List<PlaceSpending> places(SpendingPeriod period) => [
        for (final MapEntry(:key, :value)
            in groupBy(shown(period), (m) => m.placeLabel).entries)
          (place: key, cents: total(value), meals: value.length),
      ]..sort((a, b) => b.cents - a.cents);

  /// The cost of 7 days at the student's own recent daily average, and how
  /// many days that average covers. Today is left out, because it is not over.
  /// Null until there is a week of history.
  ({int cents, int days})? get nextWeek {
    final today = SpendingPeriod.day.start(now);
    final from = SpendingPeriod.day.start(now, _historyDays);
    final recent = _between(from, today);
    if (recent.isEmpty) return null;
    final days = meals.any((m) => m.at.isBefore(from))
        ? _historyDays
        : _daysBetween(minBy(recent, (m) => m.at)!.at, today);
    if (days < _fewestDays) return null;
    return (cents: (total(recent) * 7 / days).round(), days: days);
  }

  /// Counts dates, so that a clock change does not lose an hour and a day.
  static int _daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day)
          .difference(DateTime.utc(a.year, a.month, a.day))
          .inDays;
}
