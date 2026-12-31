import '../../config/app_config.dart';
import '../data/campus_time.dart';
import '../data/conditions.dart';
import '../data/data_kind.dart';
import 'open_data.dart';

/// Reads campus conditions from public sources, none of which needs a key.
class ConditionsService {
  ConditionsService(this._data, {String? campusApiUrl})
      : _campusApi = campusApiUrl ?? AppConfig.campusApiUrl;

  final OpenData _data;
  final String _campusApi;

  static const latitude = 34.24;
  static const longitude = -118.53;
  static const _point = {'latitude': '$latitude', 'longitude': '$longitude'};
  static const _zone = {'timezone': 'America/Los_Angeles'};

  static final _sunlightUri =
      Uri.https('satellite-api.open-meteo.com', '/v1/archive', {
    ..._point,
    ..._zone,
    'hourly': 'shortwave_radiation,direct_radiation,diffuse_radiation',
    'models': 'satellite_radiation_seamless',
    'past_days': '1',
    'forecast_days': '1',
  });

  static final _alertsUri = Uri.https(
      'api.weather.gov', '/alerts/active', {'point': '$latitude,$longitude'});

  static final _airUri =
      Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
    ..._point,
    ..._zone,
    'current': 'us_aqi,pm2_5,aerosol_optical_depth',
  });

  Future<CampusConditions> load() async {
    final results = await Future.wait([
      _data.get('sunlight', _sunlightUri),
      _data.get('alerts', _alertsUri,
          freshFor: const Duration(minutes: 2),
          keepFor: const Duration(hours: 1)),
      _data.get('air', _airUri),
      if (_campusApi.isNotEmpty)
        _data.get('dining', Uri.parse('$_campusApi/dining'),
            keepFor: const Duration(minutes: 30)),
    ]);
    return CampusConditions(
      sunlight: _reading(results[0], sunlightFrom, DataKind.observed,
          'NOAA GOES satellite, through Open-Meteo',
          validAt: (hours) => hours.lastOrNull?.time),
      alerts: _reading(results[1], alertsFrom, DataKind.observed,
          'National Weather Service'),
      air: _reading(results[2], airFrom, DataKind.forecast,
          'Open-Meteo air quality (CAMS model)'),
      dining: _reading(results.length > 3 ? results[3] : null, diningFrom,
          DataKind.observed, 'CSUN app'),
    );
  }

  static Reading<T>? _reading<T>(
    Fetched? fetched,
    T? Function(Object json) parse,
    DataKind kind,
    String source, {
    DateTime? Function(T value)? validAt,
  }) {
    if (fetched == null) return null;
    final T? value;
    try {
      value = parse(fetched.json);
    } on TypeError {
      return null; // The source changed its format.
    } on FormatException {
      return null;
    }
    if (value == null) return null;
    return Reading(
      value,
      kind: fetched.fromCache ? DataKind.cached : kind,
      source: source,
      fetchedAt: fetched.at,
      validAt: validAt?.call(value),
    );
  }

  /// Hours the satellite has already seen. Later hours are null in the source.
  static List<SolarHour>? sunlightFrom(Object json) {
    final hourly = (json as Map)['hourly'] as Map;
    final times = hourly['time'] as List;
    final total = hourly['shortwave_radiation'] as List;
    final direct = hourly['direct_radiation'] as List;
    final diffuse = hourly['diffuse_radiation'] as List;
    final hours = [
      for (var i = 0; i < times.length; i++)
        if ((total[i], direct[i], diffuse[i])
            case (final num t, final num d, final num f))
          SolarHour(DateTime.parse(times[i] as String), t.toDouble(),
              d.toDouble(), f.toDouble()),
    ];
    return hours.isEmpty ? null : hours;
  }

  static List<WeatherAlert> alertsFrom(Object json) => [
        for (final feature in (json as Map)['features'] as List)
          if ((feature as Map)['properties'] case final Map<String, dynamic> p)
            WeatherAlert(
              event: p['event'] as String,
              severity: p['severity'] as String? ?? 'Unknown',
              headline: p['headline'] as String? ?? '',
              description: p['description'] as String? ?? '',
              instruction: p['instruction'] as String? ?? '',
              starts: _campusTime(p['onset'] ?? p['effective']),
              ends: _campusTime(p['ends'] ?? p['expires']),
              sender: p['senderName'] as String? ?? 'National Weather Service',
            ),
      ];

  static DateTime? _campusTime(Object? text) =>
      switch (DateTime.tryParse('$text')) {
        final time? => utcToCampus(time),
        null => null,
      };

  static AirQuality? airFrom(Object json) {
    final current = (json as Map)['current'] as Map;
    final index = current['us_aqi'] as num?;
    return index == null
        ? null
        : AirQuality(
            index: index.round(),
            pm25: (current['pm2_5'] as num?)?.toDouble(),
            haze: (current['aerosol_optical_depth'] as num?)?.toDouble(),
          );
  }

  /// By name. CSUN writes "Univ" and "Univ." where the app has the whole word.
  static Map<String, VenueStatus> diningFrom(Object json) => {
        for (final v in (json as Map)['venues'] as List)
          ((v as Map)['name'] as String)
              .replaceFirst(RegExp(r'\bUniv\b\.?'), 'University'): VenueStatus(
            open: v['open'] as bool?,
            menuUrl: v['menu_url'] as String?,
          ),
      };
}
