import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherService {
  // Free OpenWeatherMap API - No key required for basic features
  // Using wttr.in as completely free alternative
  static const String baseUrl = 'https://wttr.in';
  
  Future<WeatherData?> getCurrentWeather(String city) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$city?format=j1'),
        headers: {'User-Agent': 'BargainBites/1.0'},
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final current = data['current_condition'][0];
        
        return WeatherData(
          temperature: int.parse(current['temp_F']),
          condition: current['weatherDesc'][0]['value'],
          icon: _getWeatherIcon(current['weatherCode']),
          humidity: int.parse(current['humidity']),
        );
      }
    } catch (e) {
      print('Weather API error: $e');
    }
    return null;
  }
  
  String _getWeatherIcon(String code) {
    final weatherCode = int.tryParse(code) ?? 0;
    if (weatherCode >= 200 && weatherCode < 300) return '⛈️';
    if (weatherCode >= 300 && weatherCode < 400) return '🌧️';
    if (weatherCode >= 500 && weatherCode < 600) return '🌧️';
    if (weatherCode >= 600 && weatherCode < 700) return '❄️';
    if (weatherCode >= 700 && weatherCode < 800) return '🌫️';
    if (weatherCode == 800) return '☀️';
    if (weatherCode > 800) return '☁️';
    return '🌤️';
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
