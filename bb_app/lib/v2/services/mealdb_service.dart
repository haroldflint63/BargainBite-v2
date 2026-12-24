import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/models.dart';

/// Free recipe API — TheMealDB (https://www.themealdb.com/api.php).
/// No API key required for the public test endpoint ("1"). Each meal
/// returned includes a real YouTube tutorial URL via `strYoutube`.
class MealDbService {
  MealDbService({http.Client? client}) : _client = client ?? http.Client();
  static final MealDbService instance = MealDbService();

  static const String _base = 'https://www.themealdb.com/api/json/v1/1';
  static const _categories = [
    'Vegetarian',
    'Pasta',
    'Chicken',
    'Breakfast',
    'Seafood',
    'Beef',
  ];

  final http.Client _client;
  List<Recipe> _cache = const [];
  Future<List<Recipe>>? _inFlight;

  List<Recipe> get cached => _cache;

  /// Fetches four meals from each category. Callers that arrive while a fetch
  /// is running share it. Throws only when nothing at all could be loaded.
  Future<List<Recipe>> fetchCurated() {
    if (_cache.isNotEmpty) return Future.value(_cache);
    return _inFlight ??= _fetchAll().whenComplete(() => _inFlight = null);
  }

  Future<List<Recipe>> _fetchAll() async {
    final groups = await Future.wait(_categories.map(_fetchCategory));
    final byId = <String, Recipe>{
      for (final r in groups.expand((g) => g)) r.id: r,
    };
    if (byId.isEmpty) throw Exception('TheMealDB returned no recipes');
    return _cache = List.unmodifiable(byId.values);
  }

  /// One failed request drops that recipe or category, not the whole page.
  Future<List<Recipe>> _fetchCategory(String category) async {
    final recipes = <Recipe>[];
    try {
      final stubs = await _filterByCategory(category);
      for (final stub in stubs.take(4)) {
        try {
          final full = await _lookupById('${stub['idMeal']}');
          final recipe =
              full == null ? null : _toRecipe(full, category: category);
          if (recipe != null) recipes.add(recipe);
        } catch (e) {
          debugPrint('[MealDb] recipe ${stub['idMeal']} failed: $e');
        }
      }
    } catch (e) {
      debugPrint('[MealDb] $category failed: $e');
    }
    return recipes;
  }

  Future<List<Map<String, dynamic>>> _filterByCategory(String c) async {
    final res = await _client
        .get(Uri.parse('$_base/filter.php?c=$c'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return const [];
    final body = json.decode(res.body) as Map<String, dynamic>;
    final meals = body['meals'];
    if (meals is! List) return const [];
    return meals.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>?> _lookupById(String id) async {
    final res = await _client
        .get(Uri.parse('$_base/lookup.php?i=$id'))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    final body = json.decode(res.body) as Map<String, dynamic>;
    final meals = body['meals'];
    if (meals is! List || meals.isEmpty) return null;
    return meals.first as Map<String, dynamic>;
  }

  Recipe? _toRecipe(Map<String, dynamic> m, {required String category}) {
    final id = (m['idMeal'] as String?) ?? '';
    final name = (m['strMeal'] as String?)?.trim();
    final image = (m['strMealThumb'] as String?)?.trim();
    final youtube = (m['strYoutube'] as String?)?.trim();
    final instructions = (m['strInstructions'] as String?)?.trim();
    if (id.isEmpty || name == null || image == null || image.isEmpty) {
      return null;
    }

    final ingredients = <String>[];
    for (var i = 1; i <= 20; i++) {
      final ing = (m['strIngredient$i'] as String?)?.trim();
      final qty = (m['strMeasure$i'] as String?)?.trim();
      if (ing == null || ing.isEmpty) continue;
      if (qty == null || qty.isEmpty) {
        ingredients.add(ing);
      } else {
        ingredients.add('$qty $ing');
      }
    }

    final steps = _splitSteps(instructions ?? '');
    final dorm = isDormFriendly(instructions ?? '');
    final gear = dorm
        ? const ['bowl', 'knife', 'fork']
        : const ['stove', 'pan', 'knife'];

    return Recipe(
      id: 'mdb_$id',
      name: name,
      imageUrl: image,
      minutes: _estimateMinutes(steps.length, category),
      estimatedCost: _estimateCost(category, ingredients.length),
      calories: _estimateCalories(category),
      proteinGrams: _estimateProtein(category),
      tags: [category.toLowerCase(), if (dorm) 'dorm friendly'],
      ingredients: ingredients,
      steps: steps,
      gear: gear,
      dormFriendly: dorm,
      tip: dorm
          ? 'No stove or oven step found. Check the method before you start.'
          : 'Best made in a kitchen with stovetop access.',
      videoUrl: _validVideo(youtube),
      videoCreator: 'YouTube',
    );
  }

  String? _validVideo(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasAbsolutePath) return null;
    final host = uri.host.toLowerCase();
    if (!host.contains('youtube.com') && !host.contains('youtu.be')) {
      return null;
    }
    // Must have a video ID to be playable.
    if (host.contains('youtube.com') && uri.queryParameters['v'] == null) {
      return null;
    }
    if (host.contains('youtu.be') && uri.pathSegments.isEmpty) return null;
    return trimmed;
  }

  List<String> _splitSteps(String text) {
    if (text.isEmpty) return const ['Follow the video tutorial.'];
    // TheMealDB uses \r\n between paragraphs; split on sentences too.
    final raw = text
        .replaceAll('\r\n', '\n')
        .split(RegExp(r'\n+|(?<=\.)\s+(?=[A-Z])'))
        .map((s) => s.trim())
        .where((s) => s.length > 4)
        .toList();
    if (raw.isEmpty) return [text];
    return raw.take(10).toList();
  }

  static final _needsKitchen = RegExp(
    r'\b(?:oven|bak(?:e|ing)|grill|roast|broil|fry|fried|skillet|sauce ?pan|'
    r'pans?\b|pots?\b|simmer|boil|stove|heat|wok|hob\b|sear|saut|griddle|barbecue)',
    caseSensitive: false,
  );

  /// True only for a real method (not "Make and enjoy") with no stove or oven.
  @visibleForTesting
  static bool isDormFriendly(String instructions) =>
      instructions.trim().length >= 40 && !_needsKitchen.hasMatch(instructions);

  int _estimateMinutes(int steps, String category) {
    final base = {
          'Breakfast': 10,
          'Pasta': 20,
          'Vegetarian': 25,
          'Chicken': 35,
          'Seafood': 25,
          'Beef': 40,
        }[category] ??
        25;
    return base + (steps * 2).clamp(0, 20);
  }

  double _estimateCost(String category, int ingredientCount) {
    final perIngredient = 0.45;
    final base = {
          'Breakfast': 1.5,
          'Pasta': 1.0,
          'Vegetarian': 1.2,
          'Chicken': 2.0,
          'Seafood': 3.0,
          'Beef': 3.5,
        }[category] ??
        2.0;
    return double.parse(
        (base + ingredientCount * perIngredient).toStringAsFixed(2));
  }

  int _estimateCalories(String category) {
    return {
          'Breakfast': 420,
          'Pasta': 580,
          'Vegetarian': 480,
          'Chicken': 620,
          'Seafood': 500,
          'Beef': 720,
        }[category] ??
        550;
  }

  int _estimateProtein(String category) {
    return {
          'Breakfast': 18,
          'Pasta': 22,
          'Vegetarian': 16,
          'Chicken': 38,
          'Seafood': 32,
          'Beef': 36,
        }[category] ??
        24;
  }
}
