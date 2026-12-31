import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/bb_state.dart';
import '../../data/campus_time.dart';
import '../../data/conditions.dart';
import '../../data/csun_data.dart';
import '../../planner/week_planner.dart';
import '../../nav.dart';
import '../../theme/bb_theme.dart';
import '../../widgets/bb_widgets.dart';
import '../../widgets/responsive_grid.dart';

/// Budget, next meal, next class and weather.
class TodayCards extends StatelessWidget {
  const TodayCards({super.key, required this.onOpen});

  final ValueChanged<AppPage> onOpen;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BBAppState>();
    return ResponsiveGrid(minColumnWidth: 160, evenRows: true, children: [
      _budget(state),
      _nextMeal(state),
      _nextClass(state),
      _weather(state),
    ]);
  }

  Widget _budget(BBAppState state) {
    final left = state.budgetLeft;
    final saved = state.savedThisWeek;
    return _Card(
      label: left >= 0 ? 'Left to spend this week' : 'Over budget this week',
      value: '\$${left.abs().toStringAsFixed(2)}',
      detail: [
        '\$${state.spentThisWeek.toStringAsFixed(2)} logged of '
            '\$${state.weeklyBudget.toStringAsFixed(0)}.',
        if (saved > 0) 'Saved \$${saved.toStringAsFixed(2)}.',
      ].join(' '),
      onTap: () => onOpen(AppPage.savings),
    );
  }

  Widget _nextMeal(BBAppState state) {
    final now = state.now();
    final next = state.weekPlan.nextMeal(now);
    if (next == null) {
      return _Card(
        label: 'Next planned meal',
        value: 'None yet',
        detail: 'Open your meal plan.',
        onTap: () => onOpen(AppPage.plan),
      );
    }
    final meal = next.meal;
    return _Card(
      label: 'Next planned meal',
      value: meal.title,
      detail: '${_day(next.day, now)} at ${formatMinute(meal.minute)}, about '
          '\$${meal.cost.toStringAsFixed(2)}',
      onTap: () => onOpen(AppPage.plan),
    );
  }

  Widget _nextClass(BBAppState state) {
    final next = state.nextClass;
    if (next == null) {
      return _Card(
        label: 'Next class',
        value: 'None',
        detail: 'Add your classes to plan around them.',
        onTap: () => onOpen(AppPage.plan),
      );
    }
    final now = state.now();
    final wait = next.start.difference(now).inMinutes;
    final block = next.block;
    return _Card(
      label: state.exampleSchedule ? 'Next class (example)' : 'Next class',
      value: block.label,
      detail: wait < 12 * 60
          ? 'In ${wait < 60 ? '$wait min' : '${wait ~/ 60} h ${wait % 60} min'}'
              ', ${block.placeLabel}'
          : '${_day(block.day, now)} at ${formatMinute(block.start)}, '
              '${block.placeLabel}',
      onTap: () => onOpen(AppPage.plan),
    );
  }

  Widget _weather(BBAppState state) {
    final forecast = state.forecast;
    if (forecast == null) {
      return _Card(
        label: 'Weather on campus',
        value: 'Not available',
        detail: 'Suggestions ignore the weather until it loads.',
        onTap: () => onOpen(AppPage.campus),
      );
    }
    final now = state.now();
    final advice = state.outdoorAt(now.hour);
    final coming = state.alerts?.where((a) {
      final wait = a.starts?.difference(now) ?? Duration.zero;
      return wait > Duration.zero && wait < const Duration(hours: 24);
    }).firstOrNull;
    final sun = state.conditions.sunlight?.value.lastOrNull;
    return _Card(
      label: 'Weather on campus',
      value: '${forecast.temperature}°F, ${forecast.condition.toLowerCase()}',
      detail: [
        advice.reasons.firstOrNull ?? advice.level.label,
        if (coming case WeatherAlert(:final event, :final starts?))
          '$event starts ${sameDay(starts, now) ? 'today' : 'tomorrow'} at '
              '${formatMinute(starts.hour * 60 + starts.minute)}',
        if (sun != null && sun.total > 20)
          'Satellite: ${sun.total.round()} W/m² of sunlight at '
              '${formatHour(sun.time.hour)}',
      ].join('. '),
      onTap: () => onOpen(AppPage.campus),
    );
  }

  static String _day(int day, DateTime now) => day == now.weekday - 1
      ? 'Today'
      : day == now.weekday % 7
          ? 'Tomorrow'
          : WeekPlan.dayNames[day];
}

class _Card extends StatelessWidget {
  const _Card({
    required this.label,
    required this.value,
    required this.detail,
    required this.onTap,
  });

  final String label;
  final String value;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    return GlassCard(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 124),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: BBText.caption.copyWith(color: c.muted)),
            const SizedBox(height: 6),
            Text(value, style: BBText.h2.copyWith(color: c.ink, fontSize: 19)),
            const SizedBox(height: 6),
            Text(detail, style: BBText.caption.copyWith(color: c.muted)),
          ],
        ),
      ),
    );
  }
}
