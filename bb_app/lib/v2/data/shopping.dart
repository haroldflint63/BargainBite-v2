import 'dart:math';

import 'recipe.dart';
import 'recipe_catalog.g.dart';

/// Something to buy.
class ShoppingItem {
  const ShoppingItem({
    required this.name,
    this.foodId,
    this.grams = 0,
    this.bought = false,
  });

  final String name;

  /// The matching ingredient, when the app knows it.
  final String? foodId;

  /// How much the chosen recipes use, or 0 when it is not known.
  final double grams;
  final bool bought;

  Food? get food => catalogFoods[foodId];

  /// Whole packages, because that is how stores sell food.
  int get packs => switch (food) {
        final food? when food.packGrams > 0 =>
          max(1, (grams / food.packGrams).ceil()),
        _ => 1,
      };

  /// An estimate, or null when the app has no price for this.
  int? get cents => switch (food) {
        final food? when food.packCents > 0 => packs * food.packCents,
        _ => null,
      };

  String get label => packs == 1 ? name : '$name, $packs packages';

  ShoppingItem copyWith({double? grams, bool? bought}) => ShoppingItem(
        name: name,
        foodId: foodId,
        grams: grams ?? this.grams,
        bought: bought ?? this.bought,
      );

  bool sameAs(ShoppingItem other) => foodId != null
      ? foodId == other.foodId
      : name.toLowerCase() == other.name.toLowerCase();

  Map<String, dynamic> toJson() =>
      {'name': name, 'food': foodId, 'grams': grams, 'bought': bought};

  static ShoppingItem? fromJson(Object? json) => switch (json) {
        {'name': final String name} when name.trim().isNotEmpty => ShoppingItem(
            name: name,
            foodId: json['food'] as String?,
            grams: (json['grams'] as num?)?.toDouble() ?? 0,
            bought: json['bought'] == true,
          ),
        _ => null,
      };
}

/// What has to be bought for [ingredients], for [factor] times the recipe.
List<ShoppingItem> shoppingFor(Iterable<RecipeIngredient> ingredients,
        {double factor = 1}) =>
    [
      for (final item in ingredients)
        ShoppingItem(
          name: catalogFoods[item.foodId]?.label ?? item.text,
          foodId: item.foodId,
          grams: (item.grams ?? 0) * factor,
        ),
    ];
