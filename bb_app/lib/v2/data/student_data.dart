import 'recipe.dart';

/// What a student eats. Applied to recipes before anything is ranked.
enum Diet {
  any('No restriction'),
  vegetarian('Vegetarian'),
  vegan('Vegan');

  const Diet(this.label);
  final String label;
}

/// Limits that a recommended recipe must meet. They are never relaxed quietly.
class FoodRules {
  const FoodRules({
    this.equipment = defaultEquipment,
    this.diet = Diet.any,
    this.avoid = const {},
  });

  static const defaultEquipment = {
    Equipment.fridge,
    Equipment.microwave,
    Equipment.kettle,
  };

  final Set<Equipment> equipment;
  final Diet diet;
  final Set<Allergen> avoid;

  /// Why [recipe] does not fit, or null when it does. A recipe with missing
  /// facts never fits, because the app cannot check it.
  String? conflict(Recipe recipe) {
    switch (recipe.canMakeWith(equipment)) {
      case null:
        return 'Its equipment is not verified';
      case false:
        final missing = recipe.requiredEquipment
            .where((group) => !group.any(equipment.contains))
            .map((group) =>
                group.map((e) => e.label.toLowerCase()).join(' or '));
        return missing.isEmpty
            ? 'Some ingredients must stay cold, and you have no fridge'
            : 'Needs ${missing.join(' and ')}';
      case true:
    }
    final fits = switch (diet) {
      Diet.any => true,
      Diet.vegetarian => recipe.vegetarian ?? false,
      Diet.vegan => recipe.vegan ?? false,
    };
    if (!fits) return 'Not ${diet.label.toLowerCase()}';
    if (avoid.isEmpty) return null;
    final allergens = recipe.allergens;
    if (allergens == null) return 'Its allergens are not verified';
    final found = allergens.where(avoid.contains);
    return found.isEmpty
        ? null
        : 'Contains ${found.map((a) => a.label.toLowerCase()).join(', ')}';
  }

  bool allows(Recipe recipe) => conflict(recipe) == null;
}

/// A meal the student says they ate. Savings are counted only from these.
class MealLog {
  const MealLog({
    required this.id,
    required this.name,
    required this.cents,
    required this.at,
    this.usualCents,
    this.diningDollars = false,
    this.recipeId,
    this.place,
  });

  final String id;
  final String name;

  /// What the student paid.
  final int cents;

  /// What the student says they usually pay for this meal. Null when they did
  /// not say, and then no saving is counted.
  final int? usualCents;
  final DateTime at;
  final bool diningDollars;
  final String? recipeId;

  /// Where it was bought. Null when the student did not say.
  final String? place;

  String get placeLabel =>
      place ?? (recipeId == null ? 'Place not given' : 'Cooked at home');

  int get savedCents => usualCents == null ? 0 : usualCents! - cents;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cents': cents,
        'usual_cents': usualCents,
        'at': at.toIso8601String(),
        'dining': diningDollars,
        'recipe': recipeId,
        'place': place,
      };

  static MealLog? fromJson(Object? json) => switch (json) {
        {
          'id': final String id,
          'name': final String name,
          'cents': final int cents,
          'at': final String at,
        }
            when DateTime.tryParse(at) != null =>
          MealLog(
            id: id,
            name: name,
            cents: cents,
            at: DateTime.parse(at),
            usualCents: json['usual_cents'] as int?,
            diningDollars: json['dining'] == true,
            recipeId: json['recipe'] as String?,
            place: json['place'] as String?,
          ),
        _ => null,
      };
}

/// A receipt for groceries. It is kept apart from meals, because a meal cooked
/// from them already counts what its ingredients cost.
class GroceryReceipt {
  const GroceryReceipt({
    required this.id,
    required this.store,
    required this.cents,
    required this.at,
    this.items = const [],
  });

  final String id;
  final String store;
  final int cents;
  final DateTime at;
  final List<String> items;

  Map<String, dynamic> toJson() => {
        'id': id,
        'store': store,
        'cents': cents,
        'at': at.toIso8601String(),
        'items': items,
      };

  static GroceryReceipt? fromJson(Object? json) => switch (json) {
        {
          'id': final String id,
          'store': final String store,
          'cents': final int cents,
          'at': final String at,
          'items': final List<dynamic> items,
        }
            when DateTime.tryParse(at) != null =>
          GroceryReceipt(
            id: id,
            store: store,
            cents: cents,
            at: DateTime.parse(at),
            items: items.whereType<String>().toList(),
          ),
        _ => null,
      };
}

/// Something in the student's kitchen.
class PantryItem {
  const PantryItem({
    required this.name,
    this.foodId,
    this.useBy,
    this.source = 'typed',
  });

  final String name;

  /// The matching ingredient, when the app knows it.
  final String? foodId;
  final DateTime? useBy;

  /// How it was added: typed, barcode, receipt, photo or list.
  final String source;

  Map<String, dynamic> toJson() => {
        'name': name,
        'food': foodId,
        'use_by': useBy?.toIso8601String(),
        'source': source,
      };

  static PantryItem? fromJson(Object? json) => switch (json) {
        {'name': final String name} when name.trim().isNotEmpty => PantryItem(
            name: name,
            foodId: json['food'] as String?,
            useBy: DateTime.tryParse('${json['use_by']}'),
            source: json['source'] as String? ?? 'typed',
          ),
        _ => null,
      };
}

/// A recipe the student put in the weekly plan.
class MealPick {
  const MealPick({
    required this.day,
    required this.meal,
    required this.recipeId,
  });

  /// 0 is Monday.
  final int day;

  /// Breakfast, Lunch, Snack or Dinner.
  final String meal;
  final String recipeId;

  Map<String, dynamic> toJson() =>
      {'day': day, 'meal': meal, 'recipe': recipeId};

  static MealPick? fromJson(Object? json) => switch (json) {
        {
          'day': final int day,
          'meal': final String meal,
          'recipe': final String recipe,
        }
            when day >= 0 && day <= 6 =>
          MealPick(day: day, meal: meal, recipeId: recipe),
        _ => null,
      };
}

/// The Monday that starts the week of [day].
DateTime mondayOf(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - 1));
