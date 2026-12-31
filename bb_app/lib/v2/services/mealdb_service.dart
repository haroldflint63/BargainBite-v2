import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/models.dart';
import '../data/recipes.dart';

/// The recipe called [id], when the app already has it.
Recipe? findRecipe(String id) =>
    SampleRecipes.byId(id) ?? MealDbService.instance._known[id];

/// Whether [id] is one of ours, or looks like one from TheMealDB.
bool isRecipeId(String id) =>
    SampleRecipes.byId(id) != null || RegExp(r'^mdb_\d+$').hasMatch(id);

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
  final _known = <String, Recipe>{};
  Future<List<Recipe>>? _inFlight;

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
          final recipe = await byId('mdb_${stub['idMeal']}');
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

  /// The recipe called [id], such as "mdb_52772", or null when TheMealDB has
  /// no such recipe.
  Future<Recipe?> byId(String id) async {
    if (_known[id] case final recipe?) return recipe;
    final meal = await _lookupById(id.substring(id.indexOf('_') + 1));
    final recipe = meal == null ? null : _toRecipe(meal);
    if (recipe != null) _known[id] = recipe;
    return recipe;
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

  Recipe? _toRecipe(Map<String, dynamic> m) {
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

    final evidence = equipmentIn(instructions ?? '');
    return Recipe(
      id: 'mdb_$id',
      name: name,
      imageUrl: image,
      items: [for (final text in ingredients) RecipeIngredient(text)],
      method: [
        for (final text in _splitSteps(instructions ?? '')) RecipeStep(text),
      ],
      // Seeing an oven in the method proves the recipe needs one. Not seeing
      // one proves nothing, so the equipment stays unknown.
      category: evidence.isEmpty
          ? EquipmentCategory.unknown
          : EquipmentCategory.fullKitchen,
      requiredEquipment: [
        for (final tool in evidence) [tool],
      ],
      verification: RecipeVerification.external,
      sourceName: 'TheMealDB',
      sourceUrl: 'https://www.themealdb.com/meal/$id',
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
    if (text.isEmpty) return const [];
    // TheMealDB uses \r\n between paragraphs; split on sentences too.
    final raw = text
        .replaceAll('\r\n', '\n')
        .split(RegExp(r'\n+|(?<=\.)\s+(?=[A-Z])'))
        .map((s) => s.trim())
        .where((s) => s.length > 4)
        .toList();
    if (raw.isEmpty) return [text];
    return raw;
  }

  static final _oven = RegExp(
    r'\b(?:oven|bak(?:e|ed|ing)|roast|broil|gas mark)',
    caseSensitive: false,
  );
  static final _stove = RegExp(
    r'\b(?:fry|fried|skillet|sauce ?pan|pans?\b|simmer|boil|stove|wok|hob\b|'
    r'sear|saut|griddle)',
    caseSensitive: false,
  );

  /// The kitchen equipment that [instructions] clearly call for. An empty set
  /// means unknown, not that nothing is needed.
  @visibleForTesting
  static Set<Equipment> equipmentIn(String instructions) => {
        if (_stove.hasMatch(instructions)) Equipment.stovetop,
        if (_oven.hasMatch(instructions)) Equipment.oven,
      };
}
