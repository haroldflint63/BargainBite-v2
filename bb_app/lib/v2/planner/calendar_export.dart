import '../data/models.dart';
import 'week_planner.dart';

/// The next seven days of [plan] and [classes] as an iCalendar file, for
/// Google Calendar, Apple Calendar or Outlook. Times have no zone, so they
/// mean local time.
String weekPlanToIcs(
  WeekPlan plan, {
  required DateTime from,
  List<ClassBlock> classes = const [],
}) {
  final utc = from.toUtc();
  final stamp = '${_date(utc)}T${_two(utc.hour)}${_two(utc.minute)}00Z';
  final lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//BargainByte//Week Plan//EN',
    for (var offset = 0; offset < 7; offset++)
      ..._day(plan, classes, DateTime(from.year, from.month, from.day + offset),
          stamp),
    'END:VCALENDAR',
  ];
  return '${lines.map(_fold).join('\r\n')}\r\n';
}

Iterable<String> _day(WeekPlan plan, List<ClassBlock> classes, DateTime date,
    String stamp) sync* {
  final day = date.weekday - 1;
  for (final meal in plan.days[day]) {
    yield* _event(
      uid: '${_time(date, meal.minute)}-meal',
      stamp: stamp,
      start: _time(date, meal.minute),
      end: _time(date, meal.minute + 30),
      summary: '${meal.mealName}: ${meal.title}',
      description: 'About \$${meal.cost.toStringAsFixed(2)}',
      location: meal is CampusMeal ? meal.venue.location.label : null,
    );
  }
  final monday = DateTime(date.year, date.month, date.day - day);
  for (final block in classes) {
    if (block.day != day || !block.meetsInWeekOf(monday)) continue;
    yield* _event(
      uid: '${_time(date, block.start)}-${block.id}',
      stamp: stamp,
      start: _time(date, block.start),
      end: _time(date, block.end),
      summary: block.label,
      description: block.title,
      location: block.placeLabel,
      reminderMinutes: block.reminderMinutes,
    );
  }
}

Iterable<String> _event({
  required String uid,
  required String stamp,
  required String start,
  required String end,
  required String summary,
  required String description,
  String? location,
  int? reminderMinutes,
}) =>
    [
      'BEGIN:VEVENT',
      'UID:$uid@bargainbyte',
      'DTSTAMP:$stamp',
      'DTSTART:$start',
      'DTEND:$end',
      'SUMMARY:${_escape(summary)}',
      if (description.isNotEmpty) 'DESCRIPTION:${_escape(description)}',
      if (location != null) 'LOCATION:${_escape(location)}',
      if (reminderMinutes != null) ...[
        'BEGIN:VALARM',
        'ACTION:DISPLAY',
        'DESCRIPTION:${_escape(summary)}',
        'TRIGGER:-PT${reminderMinutes}M',
        'END:VALARM',
      ],
      'END:VEVENT',
    ];

String _time(DateTime date, int minute) =>
    '${_date(date)}T${_two(minute ~/ 60)}${_two(minute % 60)}00';

String _date(DateTime d) => '${d.year}${_two(d.month)}${_two(d.day)}';

String _two(int n) => n.toString().padLeft(2, '0');

String _escape(String text) => text
    .replaceAllMapped(RegExp(r'[\\;,]'), (m) => '\\${m[0]}')
    .replaceAll('\n', r'\n');

/// The format allows 75 bytes in a line. The rest goes on indented lines.
/// Characters are at most 4 bytes, and names here are mostly plain letters.
String _fold(String line) {
  const width = 70;
  final parts = <String>[];
  var rest = line;
  while (rest.length > width) {
    parts.add(rest.substring(0, width));
    rest = rest.substring(width);
  }
  return [...parts, rest].join('\r\n ');
}
