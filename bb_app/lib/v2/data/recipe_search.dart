import 'recipe.dart';
import 'recipes.dart';
import 'student_data.dart';

/// Which kitchens to show recipes for.
enum KitchenFilter {
  all('All recipes'),
  dorm('Dorm-friendly'),
  full('Shared or full kitchen');

  const KitchenFilter(this.label);
  final String label;
}

/// The filters on the Recipes page.
class RecipeQuery {
  const RecipeQuery({
    this.text = '',
    this.kitchen = KitchenFilter.all,
    this.meal,
    this.maxCost,
    this.maxMinutes,
    this.highProtein = false,
    this.diet = Diet.any,
    this.noCooking = false,
    this.microwave = false,
    this.canUse,
    this.fitsMe = false,
  });

  final String text;
  final KitchenFilter kitchen;
  final String? meal;
  final double? maxCost;
  final int? maxMinutes;
  final bool highProtein;
  final Diet diet;

  /// Only recipes that need no heat.
  final bool noCooking;

  /// Only recipes made in a microwave.
  final bool microwave;

  /// Hides recipes that need anything else. Null means no limit.
  final Set<Equipment>? canUse;

  /// Only recipes that fit the student's own equipment, diet and allergens.
  final bool fitsMe;

  /// Whether nothing is searched for or filtered.
  bool get isEmpty =>
      text.trim().isEmpty &&
      kitchen == KitchenFilter.all &&
      meal == null &&
      maxCost == null &&
      maxMinutes == null &&
      !highProtein &&
      diet == Diet.any &&
      !noCooking &&
      !microwave &&
      canUse == null &&
      !fitsMe;

  RecipeQuery copyWith({
    String? text,
    KitchenFilter? kitchen,
    String? Function()? meal,
    double? Function()? maxCost,
    int? Function()? maxMinutes,
    bool? highProtein,
    Diet? diet,
    bool? noCooking,
    bool? microwave,
    Set<Equipment>? Function()? canUse,
    bool? fitsMe,
  }) =>
      RecipeQuery(
        text: text ?? this.text,
        kitchen: kitchen ?? this.kitchen,
        meal: meal == null ? this.meal : meal(),
        maxCost: maxCost == null ? this.maxCost : maxCost(),
        maxMinutes: maxMinutes == null ? this.maxMinutes : maxMinutes(),
        highProtein: highProtein ?? this.highProtein,
        diet: diet ?? this.diet,
        noCooking: noCooking ?? this.noCooking,
        microwave: microwave ?? this.microwave,
        canUse: canUse == null ? this.canUse : canUse(),
        fitsMe: fitsMe ?? this.fitsMe,
      );

  /// A recipe whose cost, time or equipment is unknown never passes a limit on
  /// it.
  bool allows(Recipe r, FoodRules rules) =>
      allowsFacts(r, rules) && matchesText(r);

  /// Every filter except the search words.
  bool allowsFacts(Recipe r, FoodRules rules) =>
      switch (kitchen) {
        KitchenFilter.all => true,
        KitchenFilter.dorm => r.dormFriendly,
        KitchenFilter.full => r.category == EquipmentCategory.sharedKitchen ||
            r.category == EquipmentCategory.fullKitchen,
      } &&
      (meal == null || r.meals.contains(meal)) &&
      (maxCost == null || (r.estimatedCost ?? double.infinity) <= maxCost!) &&
      (maxMinutes == null || (r.totalMinutes ?? 9999) <= maxMinutes!) &&
      (!highProtein || (r.proteinGrams ?? 0) >= Recipe.highProteinGrams) &&
      switch (diet) {
        Diet.any => true,
        Diet.vegetarian => r.vegetarian ?? false,
        Diet.vegan => r.vegan ?? false,
      } &&
      (!noCooking || r.heated == false) &&
      (!microwave || r.needs(Equipment.microwave)) &&
      (canUse == null || r.canMakeWith(canUse!) == true) &&
      (!fitsMe || rules.allows(r));

  /// True when every word appears in the name, tags or ingredients.
  bool matchesText(Recipe r) {
    final words = text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return true;
    final haystack = '${r.name} ${r.summary ?? ''} ${r.tags.join(' ')} '
            '${r.ingredients.join(' ')}'
        .toLowerCase();
    return words.every(haystack.contains);
  }
}

/// Water, salt and pepper are assumed.
const _staples = {'water', 'salt', 'pepper'};

/// Recipes most like [recipe] that fit [rules]: the more ingredients they
/// share, the closer. Those for another meal count for less.
List<Recipe> relatedRecipes(Recipe recipe, FoodRules rules, {int limit = 4}) {
  Set<String> foods(Recipe r) =>
      {for (final i in r.items) i.foodId ?? ''}.difference({..._staples, ''});
  final own = foods(recipe);
  double closeness(Recipe r) {
    final other = foods(r);
    final shared = own.intersection(other).length;
    if (shared == 0) return 0;
    final sameMeal = r.meals.any(recipe.meals.contains);
    return shared / own.union(other).length * (sameMeal ? 1 : 0.5);
  }

  final scored = [
    for (final r in SampleRecipes.all)
      if (r.id != recipe.id && rules.allows(r)) (r, closeness(r)),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  return [
    for (final (r, score) in scored.take(limit))
      if (score > 0) r,
  ];
}

/// How much of a recipe is already in the pantry.
class PantryMatch {
  PantryMatch(this.recipe, Iterable<PantryItem> pantry)
      : missing = [
          for (final item in recipe.items)
            if (_counts(item) && !pantry.any((p) => _same(p, item))) item,
        ];

  final Recipe recipe;
  final List<RecipeIngredient> missing;

  int get needed => recipe.items.where(_counts).length;
  int get have => needed - missing.length;

  /// Recipes that use something from [pantry], fewest missing first.
  static List<PantryMatch> best(
          Iterable<Recipe> recipes, Iterable<PantryItem> pantry) =>
      [
        for (final r in recipes) PantryMatch(r, pantry),
      ].where((m) => m.have > 0).toList()
        ..sort((a, b) => a.missing.length != b.missing.length
            ? a.missing.length - b.missing.length
            : b.have - a.have);

  static bool _counts(RecipeIngredient i) =>
      !i.optional && !_staples.contains(i.foodId);

  static bool _same(PantryItem p, RecipeIngredient i) => p.foodId != null
      ? p.foodId == i.foodId
      : i.text.toLowerCase().contains(p.name.toLowerCase());
}
