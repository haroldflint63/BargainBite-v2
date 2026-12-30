import 'data_kind.dart';

/// A value with where it came from and how old it is.
class Reading<T> {
  const Reading(
    this.value, {
    required this.kind,
    required this.source,
    required this.fetchedAt,
    this.validAt,
  });

  final T value;
  final DataKind kind;
  final String source;
  final DateTime fetchedAt;

  /// The time the value describes, in campus time. Null when it has none.
  final DateTime? validAt;
}

/// One hour of sunlight seen by a weather satellite, in watts per square meter.
class SolarHour {
  const SolarHour(this.time, this.total, this.direct, this.diffuse);

  final DateTime time;
  final double total;

  /// Sunlight straight from the sun, which shade blocks.
  final double direct;

  /// Sunlight scattered by the sky, which shade blocks only partly.
  final double diffuse;
}

/// A National Weather Service alert, in its own words.
class WeatherAlert {
  const WeatherAlert({
    required this.event,
    required this.severity,
    required this.headline,
    required this.description,
    required this.instruction,
    required this.starts,
    required this.ends,
    required this.sender,
  });

  final String event;

  /// Extreme, Severe, Moderate, Minor or Unknown.
  final String severity;
  final String headline;
  final String description;
  final String instruction;

  /// Campus time, or null when the source does not say. An alert is often sent
  /// a day before it starts.
  final DateTime? starts;
  final DateTime? ends;
  final String sender;

  /// The forecast office's page for campus, which shows the full alert.
  static const officialPage =
      'https://forecast.weather.gov/MapClick.php?lat=34.24&lon=-118.53';

  /// Whether it applies at some time in the hour that begins at [hour]. An
  /// unknown start or end counts as if it did.
  bool covers(DateTime hour) {
    final next = hour.add(const Duration(hours: 1));
    return (starts?.isBefore(next) ?? true) && !isOver(hour);
  }

  bool isOver(DateTime now) => !(ends?.isAfter(now) ?? true);

  /// A watch means it could happen, so only warnings and the like count.
  bool get serious =>
      (severity == 'Extreme' || severity == 'Severe') &&
      !event.endsWith('Watch');
}

class AirQuality {
  const AirQuality({
    required this.index,
    required this.pm25,
    required this.haze,
  });

  /// The U.S. air quality index.
  final int index;

  /// Fine particles, in micrograms per cubic meter.
  final double? pm25;

  /// Aerosol optical depth: how much the air dims sunlight.
  final double? haze;

  /// The EPA's name for this range.
  String get label => switch (index) {
        <= 50 => 'Good',
        <= 100 => 'Moderate',
        <= 150 => 'Unhealthy for sensitive groups',
        <= 200 => 'Unhealthy',
        <= 300 => 'Very unhealthy',
        _ => 'Hazardous',
      };
}

/// Open or closed, as CSUN's own app reports it.
class VenueStatus {
  const VenueStatus({required this.open, required this.menuUrl});

  final bool? open;
  final String? menuUrl;
}

/// What the app knows about the campus right now, besides the forecast.
/// Anything null could not be read.
class CampusConditions {
  const CampusConditions({this.sunlight, this.alerts, this.air, this.dining});

  final Reading<List<SolarHour>>? sunlight;
  final Reading<List<WeatherAlert>>? alerts;
  final Reading<AirQuality>? air;

  /// Status by venue name.
  final Reading<Map<String, VenueStatus>>? dining;
}
