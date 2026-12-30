import 'dart:math';

/// Where the sun is in the sky, in degrees.
class SunPosition {
  const SunPosition({required this.azimuth, required this.elevation});

  /// NOAA's solar position formulas, good to a fraction of a degree here.
  factory SunPosition.at(DateTime time, double latitude, double longitude) {
    final utc = time.toUtc();
    final days =
        utc.millisecondsSinceEpoch / Duration.millisecondsPerDay + 2440587.5;
    final t = (days - 2451545) / 36525;
    final meanLongitude = (280.46646 + t * (36000.76983 + t * 0.0003032)) % 360;
    final anomaly = _rad(357.52911 + t * (35999.05029 - 0.0001537 * t));
    final eccentricity = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
    final center = sin(anomaly) * (1.914602 - t * (0.004817 + 0.000014 * t)) +
        sin(2 * anomaly) * (0.019993 - 0.000101 * t) +
        sin(3 * anomaly) * 0.000289;
    final node = _rad(125.04 - 1934.136 * t);
    final apparent =
        _rad(meanLongitude + center - 0.00569 - 0.00478 * sin(node));
    final tilt = _rad(23.439291 - 0.0130042 * t + 0.00256 * cos(node));
    final declination = asin(sin(tilt) * sin(apparent));

    final y = pow(tan(tilt / 2), 2).toDouble();
    final l = _rad(meanLongitude);
    final equationOfTime = 4 *
        _deg(y * sin(2 * l) -
            2 * eccentricity * sin(anomaly) +
            4 * eccentricity * y * sin(anomaly) * cos(2 * l) -
            0.5 * y * y * sin(4 * l) -
            1.25 * eccentricity * eccentricity * sin(2 * anomaly));

    final minutes = utc.hour * 60 + utc.minute + utc.second / 60;
    final solarMinutes = (minutes + equationOfTime + 4 * longitude) % 1440;
    final hourAngle = _rad(solarMinutes / 4 - 180);
    final lat = _rad(latitude);
    final up = sin(lat) * sin(declination) +
        cos(lat) * cos(declination) * cos(hourAngle);
    final azimuth = atan2(sin(hourAngle),
        cos(hourAngle) * sin(lat) - tan(declination) * cos(lat));
    return SunPosition(
      azimuth: (_deg(azimuth) + 180) % 360,
      elevation: _deg(asin(up.clamp(-1.0, 1.0))),
    );
  }

  /// Clockwise from north.
  final double azimuth;

  /// Above the horizon. Negative at night.
  final double elevation;

  bool get isUp => elevation > 0;

  /// The share of a beam from the sun that lands on level ground.
  double get levelShare => isUp ? sin(_rad(elevation)) : 0;

  static double _rad(double degrees) => degrees * pi / 180;
  static double _deg(double radians) => radians * 180 / pi;
}
