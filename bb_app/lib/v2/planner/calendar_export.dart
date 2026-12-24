import '../data/csun_data.dart';
import 'week_planner.dart';

/// The next seven days of [plan] as an iCalendar file, for Google Calendar,
/// Apple Calendar or Outlook. Times have no zone, so they mean local time.
String weekPlanToIcs(WeekPlan plan, {required DateTime from}) {
  final stamp = '${_date(from.toUtc())}T${_two(from.toUtc().hour)}'
      '${_two(from.toUtc().minute)}00Z';
  final lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//BargainByte//Week Plan//EN',
    for (var offset = 0; offset < 7; offset++)
      ..._day(plan, DateTime(from.year, from.month, from.day + offset), stamp),
    'END:VCALENDAR',
  ];
  return '${lines.join('\r\n')}\r\n';
}

Iterable<String> _day(WeekPlan plan, DateTime date, String stamp) sync* {
  for (final meal in plan.days[date.weekday - 1]) {
    final start = '${_date(date)}T${_two(meal.hour)}';
    yield* [
      'BEGIN:VEVENT',
      'UID:$start-meal@bargainbyte',
      'DTSTAMP:$stamp',
      'DTSTART:${start}0000',
      'DTEND:${start}3000',
      'SUMMARY:${_escape('${meal.mealName}: ${meal.title}')}',
      'DESCRIPTION:About \$${meal.cost.toStringAsFixed(2)}',
      if (meal is CampusMeal) 'LOCATION:${_escape(meal.venue.location.label)}',
      'END:VEVENT',
    ];
  }
}

String _date(DateTime d) => '${d.year}${_two(d.month)}${_two(d.day)}';

String _two(int n) => n.toString().padLeft(2, '0');

String _escape(String text) =>
    text.replaceAllMapped(RegExp(r'[\\;,]'), (m) => '\\${m[0]}');
