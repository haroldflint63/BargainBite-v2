import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class WeatherService {
  // wttr.in is free and needs no key.
  static const String baseUrl = 'https://wttr.in';

  Future<WeatherData?> getCurrentWeather(String city) async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/$city?format=j1'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final current = data['current_condition'][0];
        final condition = (current['weatherDesc'][0]['value'] as String).trim();

        return WeatherData(
          temperature: int.parse(current['temp_F']),
          condition: condition,
          icon: iconFor(int.parse(current['weatherCode']), condition),
          humidity: int.parse(current['humidity']),
        );
      }
    } catch (e) {
      debugPrint('Weather API error: $e');
    }
    return null;
  }

  /// Maps wttr.in's World Weather Online codes to an emoji.
  @visibleForTesting
  static String iconFor(int code, String condition) {
    if (code == 113) return condition == 'Clear' ? '🌙' : '☀️';
    if (code == 116) return '⛅';
    if (code == 119 || code == 122) return '☁️';
    if (const {143, 248, 260}.contains(code)) return '🌫️';
    if (const {200, 386, 389, 392, 395}.contains(code)) return '⛈️';
    if (const {179, 182, 185, 227, 230}.contains(code) ||
        (code >= 317 && code <= 350) ||
        (code >= 362 && code <= 377)) {
      return '❄️';
    }
    return '🌧️';
  }

  List<String> getFoodSuggestions(int temperature, String condition) {
    if (temperature > 80) {
      return ['Salads', 'Smoothies', 'Cold Sandwiches', 'Ice Cream'];
    } else if (temperature > 60) {
      return ['Pizza', 'Burgers', 'Tacos', 'Sandwiches'];
    } else if (temperature > 40) {
      return ['Soup', 'Hot Coffee', 'Pasta', 'Stew'];
    } else {
      return ['Hot Soup', 'Coffee', 'Chili', 'Hot Chocolate'];
    }
  }
}

class WeatherData {
  final int temperature;
  final String condition;
  final String icon;
  final int humidity;

  WeatherData({
    required this.temperature,
    required this.condition,
    required this.icon,
    required this.humidity,
  });
}
