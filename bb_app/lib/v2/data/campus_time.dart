/// Campus time, whatever clock the viewer's device is set to.
///
/// Times in the app are plain [DateTime]s that hold the Los Angeles date and
/// hour. Use [campusToUtc] before comparing one with a real instant.
DateTime campusNow() => utcToCampus(DateTime.now().toUtc());

bool sameDay(DateTime? a, DateTime b) =>
    a?.year == b.year && a?.month == b.month && a?.day == b.day;

DateTime utcToCampus(DateTime utc) {
  final t = utc.toUtc().add(Duration(hours: _offsetHours(utc.toUtc())));
  return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
}

DateTime campusToUtc(DateTime campus) {
  final wall = DateTime.utc(campus.year, campus.month, campus.day, campus.hour,
      campus.minute, campus.second);
  final standard = wall.add(const Duration(hours: 8));
  return wall.subtract(Duration(hours: _offsetHours(standard)));
}

/// US daylight time runs from 2 AM on the second Sunday in March to 2 AM on
/// the first Sunday in November.
int _offsetHours(DateTime utc) {
  final start = _sunday(utc.year, 3, 2).add(const Duration(hours: 10));
  final end = _sunday(utc.year, 11, 1).add(const Duration(hours: 9));
  return !utc.isBefore(start) && utc.isBefore(end) ? -7 : -8;
}

DateTime _sunday(int year, int month, int nth) {
  final first = DateTime.utc(year, month);
  return DateTime.utc(year, month, 1 + (7 - first.weekday) % 7 + 7 * (nth - 1));
}
