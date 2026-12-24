import 'dart:convert';
import 'package:http/http.dart' as http;

class NutritionService {
  // Using free nutrition API - USDA FoodData Central (no key required for basic search)
  // Alternative: nutritionix has a free tier with registration
  static const String baseUrl = 'https://api.nal.usda.gov/fdc/v1';

  Future<NutritionData?> getNutritionInfo(String foodName) async {
    try {
      // Using Open Food Facts as completely free alternative
      final response = await http.get(
        Uri.parse(
            'https://world.openfoodfacts.org/cgi/search.pl?search_terms=$foodName&search_simple=1&json=1&page_size=1'),
        headers: {'User-Agent': 'BargainBites/1.0'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['products'] != null && (data['products'] as List).isNotEmpty) {
          final product = data['products'][0];
          final nutriments = product['nutriments'] ?? {};

          return NutritionData(
            calories: (nutriments['energy-kcal_100g'] ?? 200).toDouble(),
            protein: (nutriments['proteins_100g'] ?? 10).toDouble(),
            carbs: (nutriments['carbohydrates_100g'] ?? 30).toDouble(),
            fat: (nutriments['fat_100g'] ?? 8).toDouble(),
            fiber: (nutriments['fiber_100g'] ?? 2).toDouble(),
          );
        }
      }
    } catch (e) {
      print('Nutrition API error: $e');
    }

    // Return estimated values if API fails
    return NutritionData.estimated(foodName);
  }
}

class NutritionData {
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;

  NutritionData({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
  });

  // Estimated nutrition based on food type
  factory NutritionData.estimated(String foodName) {
    final lower = foodName.toLowerCase();

    if (lower.contains('burger')) {
      return NutritionData(
          calories: 540, protein: 25, carbs: 45, fat: 28, fiber: 3);
    } else if (lower.contains('salad')) {
      return NutritionData(
          calories: 180, protein: 8, carbs: 15, fat: 9, fiber: 5);
    } else if (lower.contains('pizza')) {
      return NutritionData(
          calories: 285, protein: 12, carbs: 36, fat: 10, fiber: 2);
    } else if (lower.contains('taco') || lower.contains('burrito')) {
      return NutritionData(
          calories: 350, protein: 18, carbs: 42, fat: 12, fiber: 6);
    } else if (lower.contains('sandwich')) {
      return NutritionData(
          calories: 320, protein: 15, carbs: 38, fat: 11, fiber: 3);
    } else if (lower.contains('coffee')) {
      return NutritionData(
          calories: 5, protein: 0.3, carbs: 0, fat: 0, fiber: 0);
    } else {
      return NutritionData(
          calories: 250, protein: 10, carbs: 30, fat: 10, fiber: 3);
    }
  }

  String get healthScore {
    final score = (protein * 4 + fiber * 10) / (fat + carbs / 2);
    if (score > 2) return 'Excellent';
    if (score > 1.5) return 'Good';
    if (score > 1) return 'Fair';
    return 'Moderate';
  }

  String get healthEmoji {
    final score = healthScore;
    if (score == 'Excellent') return '💚';
    if (score == 'Good') return '🟢';
    if (score == 'Fair') return '🟡';
    return '🟠';
  }
}
