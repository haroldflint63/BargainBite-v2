import '../data/bb_state.dart';
import 'food_option.dart';

/// What suits today's weather or timetable, and the reason to show with it.
class TodayRule {
  const TodayRule(this.note, this.suits);

  final String note;
  final bool Function(FoodOption option) suits;

  /// A class that starts within this time calls for something quick.
  static const _soon = 120;

  /// From the next class. Null when none starts soon.
  static TodayRule? beforeClass(BBAppState state) {
    final next = state.nextClass;
    if (next == null) return null;
    final minutes = next.start.difference(state.now()).inMinutes;
    if (minutes > _soon) return null;
    return TodayRule(
      '${next.block.label} starts in $minutes minutes, so these take 10 '
      'minutes or less.',
      (o) => (o.minutes ?? 99) <= 10,
    );
  }

  /// From the forecast for this hour. Null when it is mild or not known.
  static TodayRule? weather(BBAppState state) {
    final hour = state.forecast?.at(state.now().hour);
    if (hour == null) return null;
    final feels = hour.feelsLike ?? hour.temperature;
    final rain = hour.rainChance;
    return switch (feels) {
      _ when rain >= 50 => TodayRule(
          'The chance of rain is $rain%, so these are warm and made indoors.',
          (o) => o.cooked && o.warm == true),
      > 80 => TodayRule('It feels like $feels°F, so these need no heat.',
          (o) => o.warm == false),
      < 60 => TodayRule('It feels like $feels°F, so these are served warm.',
          (o) => o.warm == true),
      _ => null,
    };
  }
}
