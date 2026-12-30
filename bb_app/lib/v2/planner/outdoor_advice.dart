import '../data/conditions.dart';
import '../services/forecast_service.dart';

enum OutdoorLevel {
  good('Good for walking'),
  care('Take care outside'),
  avoid('Best to stay inside');

  const OutdoorLevel(this.label);
  final String label;
}

/// How comfortable a walk is at one hour, and why.
///
/// The limits are published ones, not our own: heat index from the National
/// Weather Service, UV index and air quality from the EPA.
class OutdoorAdvice {
  const OutdoorAdvice(this.level, this.reasons);

  factory OutdoorAdvice.at(
      int hour, Forecast? forecast, CampusConditions conditions) {
    var level = OutdoorLevel.good;
    final reasons = <String>[];
    void add(OutdoorLevel at, String reason) {
      if (at.index > level.index) level = at;
      reasons.add(reason);
    }

    for (final alert in conditions.alerts?.value ?? const <WeatherAlert>[]) {
      add(alert.serious ? OutdoorLevel.avoid : OutdoorLevel.care,
          '${alert.event} from the National Weather Service');
    }
    final h = forecast?.at(hour);
    if (h != null) {
      final feels = h.feelsLike ?? h.temperature;
      if (feels >= 103) {
        add(OutdoorLevel.avoid, 'Feels like $feels°F, in the danger range');
      } else if (feels >= 90) {
        add(OutdoorLevel.care, 'Feels like $feels°F');
      } else if (feels <= 40) {
        add(OutdoorLevel.care, 'Feels like $feels°F, so bring a jacket');
      }
      if (h.rainChance >= 50) {
        add(OutdoorLevel.care, '${h.rainChance}% chance of rain');
      }
      final uv = h.uv;
      if (uv != null && uv >= 11) {
        add(OutdoorLevel.avoid, 'UV index ${uv.round()}, extreme');
      } else if (uv != null && uv >= 6) {
        add(OutdoorLevel.care,
            'UV index ${uv.round()}, ${uv >= 8 ? 'very high' : 'high'}');
      }
    }
    final air = conditions.air?.value;
    if (air != null && air.index > 150) {
      add(OutdoorLevel.avoid, 'Air quality is ${air.label.toLowerCase()}');
    } else if (air != null && air.index > 100) {
      add(OutdoorLevel.care, 'Air quality is ${air.label.toLowerCase()}');
    }
    return OutdoorAdvice(level, reasons);
  }

  final OutdoorLevel level;
  final List<String> reasons;

  /// The longest walk to suggest without asking, in minutes.
  int get longestWalk => switch (level) {
        OutdoorLevel.good => 15,
        OutdoorLevel.care => 8,
        OutdoorLevel.avoid => 4,
      };
}
