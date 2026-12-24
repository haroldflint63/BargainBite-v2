import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service for fetching food images from free APIs
/// Uses Foodish API (completely free, no API key required)
class FoodImageService {
  // Foodish API - completely free, no registration needed
  static const String _foodishBaseUrl = 'https://foodish-api.com/api';

  /// Get a random food image URL by category
  /// Categories: burger, pizza, pasta, dessert, salad, etc.
  Future<String?> getRandomFoodImage(String category) async {
    try {
      final normalizedCategory = _normalizeCategory(category);
      final response = await http
          .get(
            Uri.parse('$_foodishBaseUrl/images/$normalizedCategory'),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['image'] as String?;
      }
    } catch (e) {
      // Fallback to default category if specific fails
      try {
        final response = await http
            .get(
              Uri.parse(_foodishBaseUrl),
            )
            .timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          return data['image'] as String?;
        }
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  /// Get multiple food images for variety
  Future<List<String>> getMultipleFoodImages(int count) async {
    final List<String> images = [];
    for (int i = 0; i < count; i++) {
      try {
        final response = await http
            .get(
              Uri.parse(_foodishBaseUrl),
            )
            .timeout(const Duration(seconds: 3));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final imageUrl = data['image'] as String?;
          if (imageUrl != null) {
            images.add(imageUrl);
          }
        }
      } catch (e) {
        continue;
      }
    }
    return images;
  }

  /// Normalize food category name to match API categories
  String _normalizeCategory(String category) {
    final normalized = category.toLowerCase().trim();

    // Map common food names to Foodish categories
    if (normalized.contains('burger') || normalized.contains('hamburger')) {
      return 'burger';
    } else if (normalized.contains('pizza')) {
      return 'pizza';
    } else if (normalized.contains('pasta') ||
        normalized.contains('spaghetti')) {
      return 'pasta';
    } else if (normalized.contains('dessert') ||
        normalized.contains('cake') ||
        normalized.contains('ice cream') ||
        normalized.contains('cookie')) {
      return 'dessert';
    } else if (normalized.contains('biryani') || normalized.contains('rice')) {
      return 'biryani';
    } else if (normalized.contains('butter chicken') ||
        normalized.contains('curry')) {
      return 'butter-chicken';
    } else if (normalized.contains('dosa')) {
      return 'dosa';
    } else if (normalized.contains('idly') || normalized.contains('idli')) {
      return 'idly';
    } else if (normalized.contains('samosa')) {
      return 'samosa';
    }

    // Default fallback
    return 'burger';
  }

  /// Get cached placeholder images for offline/fallback
  Map<String, String> getPlaceholderImages() {
    return {
      'burger':
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400',
      'pizza':
          'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=400',
      'salad':
          'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=400',
      'pasta':
          'https://images.unsplash.com/photo-1621996346565-e3dbc646d9a9?w=400',
      'dessert':
          'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=400',
      'coffee':
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=400',
      'taco': 'https://images.unsplash.com/photo-1551504734-5ee1c4a1479b?w=400',
      'sandwich':
          'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=400',
      'sushi':
          'https://images.unsplash.com/photo-1579584425555-c3ce17fd4351?w=400',
      'breakfast':
          'https://images.unsplash.com/photo-1533089860892-a7c6f0a88666?w=400',
    };
  }
}
