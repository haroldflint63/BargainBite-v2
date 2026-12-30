import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Today's weather on campus, by hour.
class Forecast {
  const Forecast({
    required this.temperature,
    required this.code,
    required this.isDay,
    required this.hours,
    this.feelsLike,
    this.humidity,
    this.wind,
    this.gusts,
    this.cloudCover,
    this.uv,
    this.visibilityMiles,
  });

  static int _hourOf(Object? time) => DateTime.tryParse('$time')?.hour ?? 12;

  factory Forecast.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final hourly = json['hourly'] as Map<String, dynamic>;
    final temperatures = hourly['temperature_2m'] as List;
    final rain = hourly['precipitation_probability'] as List;
    num? at(String field, int hour) => switch (hourly[field]) {
          final List<dynamic> values when hour < values.length =>
            values[hour] as num?,
          _ => null,
        };
    return Forecast(
      temperature: (current['temperature_2m'] as num).round(),
      code: (current['weather_code'] as num).toInt(),
      isDay: current['is_day'] == 1,
      feelsLike: (current['apparent_temperature'] as num?)?.round(),
      humidity: (current['relative_humidity_2m'] as num?)?.round(),
      wind: (current['wind_speed_10m'] as num?)?.round(),
      gusts: (current['wind_gusts_10m'] as num?)?.round(),
      cloudCover: (current['cloud_cover'] as num?)?.round(),
      uv: (current['uv_index'] as num?)?.toDouble(),
      visibilityMiles: switch (at('visibility', _hourOf(current['time']))) {
        final num meters => meters / 1609.344,
        _ => null,
      },
      hours: [
        for (var h = 0; h < temperatures.length && h < 24; h++)
          HourForecast(
            hour: h,
            temperature: (temperatures[h] as num).round(),
            rainChance: (rain[h] as num?)?.round() ?? 0,
            feelsLike: at('apparent_temperature', h)?.round(),
            uv: at('uv_index', h)?.toDouble(),
            cloudCover: at('cloud_cover', h)?.round(),
            wind: at('wind_speed_10m', h)?.round(),
            sunlight: at('shortwave_radiation', h)?.toDouble(),
            directBeam: at('direct_normal_irradiance', h)?.toDouble(),
          ),
      ],
    );
  }

  final int temperature;

  /// A WMO weather code.
  final int code;
  final bool isDay;

  final int? feelsLike;
  final int? humidity;

  /// Miles per hour.
  final int? wind;
  final int? gusts;

  /// Percent of the sky.
  final int? cloudCover;
  final double? uv;
  final double? visibilityMiles;

  /// One entry per hour of today, starting at midnight.
  final List<HourForecast> hours;

  static const _likelyRain = 50;

  String get condition => switch (code) {
        0 || 1 => isDay ? 'Sunny' : 'Clear',
        2 => 'Partly cloudy',
        3 => 'Cloudy',
        45 || 48 => 'Foggy',
        >= 71 && <= 77 || 85 || 86 => 'Snow',
        >= 95 => 'Thunderstorms',
        _ => 'Rain',
      };

  IconData get icon => switch (condition) {
        'Sunny' => Icons.wb_sunny_rounded,
        'Clear' => Icons.nightlight_round,
        'Partly cloudy' || 'Cloudy' => Icons.cloud_rounded,
        'Foggy' => Icons.foggy,
        'Snow' => Icons.ac_unit_rounded,
        'Thunderstorms' => Icons.thunderstorm_rounded,
        _ => Icons.water_drop_rounded,
      };

  HourForecast? at(int hour) => hours.where((h) => h.hour == hour).firstOrNull;

  /// The first hour from [hour] on when rain is likely, or null.
  int? nextRain(int hour) => hours
      .where((h) => h.hour >= hour && h.rainChance >= _likelyRain)
      .firstOrNull
      ?.hour;
}

class HourForecast {
  const HourForecast({
    required this.hour,
    required this.temperature,
    required this.rainChance,
    this.feelsLike,
    this.uv,
    this.cloudCover,
    this.wind,
    this.sunlight,
    this.directBeam,
  });

  final int hour;
  final int temperature;
  final int rainChance;
  final int? feelsLike;
  final double? uv;
  final int? cloudCover;
  final int? wind;

  /// Expected sunlight on level ground, in watts per square meter.
  final double? sunlight;

  /// Expected sunlight on a surface that faces the sun.
  final double? directBeam;
}

/// Reads [Open-Meteo](https://open-meteo.com), which is free and needs no key.
class ForecastService {
  ForecastService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static final _uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '34.24',
    'longitude': '-118.53',
    'current': 'temperature_2m,apparent_temperature,relative_humidity_2m,'
        'weather_code,is_day,wind_speed_10m,wind_gusts_10m,cloud_cover,uv_index',
    'hourly': 'temperature_2m,apparent_temperature,'
        'precipitation_probability,cloud_cover,uv_index,shortwave_radiation,'
        'direct_normal_irradiance,wind_speed_10m,visibility',
    'temperature_unit': 'fahrenheit',
    'wind_speed_unit': 'mph',
    'timezone': 'America/Los_Angeles',
    'forecast_days': '1',
  });

  /// Returns null when the forecast is unavailable.
  Future<Forecast?> today() async {
    try {
      final response =
          await _client.get(_uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;
      return Forecast.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('[ForecastService] $e');
      return null;
    }
  }
}
