/// Cooking equipment that decides whether a student can make a recipe.
/// Bowls, forks, mugs and other basic utensils are assumed.
enum Equipment {
  fridge('Mini fridge'),
  microwave('Microwave', heats: true),
  kettle('Electric kettle', heats: true),
  blender('Blender'),
  riceCooker('Rice cooker', heats: true),
  airFryer('Air fryer', heats: true),
  stovetop('Stovetop', heats: true),
  oven('Oven', heats: true);

  const Equipment(this.label, {this.heats = false});
  final String label;
  final bool heats;
}

/// How much skill a recipe takes. [Recipe.difficulty] has the rule.
enum Difficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Takes practice');

  const Difficulty(this.label);
  final String label;
}

/// The simplest kitchen a recipe can be made in.
enum EquipmentCategory {
  noAppliances('No appliances', dorm: true),
  noCook('No cooking', dorm: true),
  dormRefrigerated('Mini fridge', dorm: true),
  dormMicrowave('Microwave', dorm: true),
  dormKettle('Electric kettle', dorm: true),
  dormBlender('Blender', dorm: true),
  dormBasic('Basic dorm kit', dorm: true),
  sharedKitchen('Shared kitchen'),
  fullKitchen('Full kitchen'),
  unknown('Equipment not verified');

  const EquipmentCategory(this.label, {this.dorm = false});
  final String label;

  /// No stove, oven, air fryer or rice cooker. Housing rules still vary.
  final bool dorm;
}

/// The nine major food allergens in United States labeling law.
enum Allergen {
  egg('Egg'),
  fish('Fish'),
  milk('Milk'),
  peanuts('Peanuts'),
  sesame('Sesame'),
  shellfish('Shellfish'),
  soy('Soy'),
  treenuts('Tree nuts'),
  wheat('Wheat');

  const Allergen(this.label);
  final String label;
}

/// A grocery item, with the package used to estimate its cost.
class Food {
  const Food({
    required this.id,
    required this.label,
    required this.packGrams,
    required this.packCents,
    required this.needsCold,
    this.priceMonth,
  });

  final String id;
  final String label;
  final double packGrams;
  final int packCents;
  final bool needsCold;

  /// Month of the BLS national average behind [packCents], such as "2026-11".
  /// Null when the price is our own estimate.
  final String? priceMonth;
}

class RecipeIngredient {
  const RecipeIngredient(
    this.text, {
    this.foodId,
    this.grams,
    this.optional = false,
  });

  final String text;
  final String? foodId;
  final double? grams;
  final bool optional;
}

class RecipeStep {
  const RecipeStep(this.text, {this.seconds = 0, this.passive = false});

  final String text;

  /// Length of the timer for this step, or 0 when it has none.
  final int seconds;

  /// True when the food needs no attention, such as chilling or soaking.
  final bool passive;
}

/// How far the facts on a recipe can be trusted.
enum RecipeVerification {
  /// Written for BargainByte, with nutrition and cost worked out from its
  /// ingredients. Nobody has cooked these as a formal kitchen test.
  calculated,

  /// From another site, shown as published. Facts it leaves out stay unknown.
  external,
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.items,
    required this.method,
    this.summary,
    this.category = EquipmentCategory.unknown,
    this.requiredEquipment = const [],
    this.optionalEquipment = const [],
    this.servings,
    this.prepMinutes,
    this.cookMinutes,
    this.passiveMinutes,
    this.cleanupMinutes,
    this.estimatedCost,
    this.calories,
    this.proteinGrams,
    this.carbGrams,
    this.fatGrams,
    this.fiberGrams,
    this.sodiumMg,
    this.meals = const [],
    this.allergens,
    this.vegetarian,
    this.vegan,
    this.needsColdStorage,
    this.verification = RecipeVerification.calculated,
    this.sourceName = 'BargainByte',
    this.sourceUrl,
    this.updated,
    this.tip,
    this.swap,
    this.dealId,
    this.videoUrl,
    this.videoTitle,
    this.videoCreator,
    this.photoCredit,
    this.photoPage,
  });

  final String id;
  final String name;
  final String? summary;

  /// A web address, a bundled asset path, or empty when there is no photo.
  final String imageUrl;
  final List<RecipeIngredient> items;
  final List<RecipeStep> method;

  final EquipmentCategory category;

  /// Every group is needed. Any one item in a group is enough.
  final List<List<Equipment>> requiredEquipment;
  final List<Equipment> optionalEquipment;

  final int? servings;
  final int? prepMinutes;
  final int? cookMinutes;
  final int? passiveMinutes;
  final int? cleanupMinutes;

  // Cost and nutrition are for one serving. Null means unknown.
  final double? estimatedCost;
  final int? calories;
  final int? proteinGrams;
  final int? carbGrams;
  final int? fatGrams;
  final int? fiberGrams;
  final int? sodiumMg;

  final List<String> meals;

  /// Null when the ingredients have not been checked for allergens.
  final List<Allergen>? allergens;
  final bool? vegetarian;
  final bool? vegan;
  final bool? needsColdStorage;

  final RecipeVerification verification;
  final String sourceName;
  final String? sourceUrl;
  final String? updated;

  final String? tip;
  final String? swap;
  final String? dealId;
  final String? videoUrl;
  final String? videoTitle;
  final String? videoCreator;
  final String? photoCredit;
  final String? photoPage;

  List<String> get ingredients => [for (final i in items) i.text];
  List<String> get steps => [for (final s in method) s.text];

  /// Minutes of hands-on work, without waiting time such as chilling.
  int? get minutes => prepMinutes == null || cookMinutes == null
      ? null
      : prepMinutes! + cookMinutes!;

  int? get totalMinutes => minutes == null || passiveMinutes == null
      ? null
      : minutes! + passiveMinutes!;

  bool get dormFriendly => category.dorm;

  /// Whether the food is heated. Null when the equipment is not known.
  bool? get heated => category == EquipmentCategory.unknown
      ? null
      : requiredEquipment.any((group) => group.any((e) => e.heats));

  bool needs(Equipment tool) => requiredEquipment.any((g) => g.contains(tool));

  /// Without a stovetop or oven nothing has to be watched, so it is easy. With
  /// one, the number of steps decides. Null when the equipment is not known.
  Difficulty? get difficulty => category == EquipmentCategory.unknown
      ? null
      : !needs(Equipment.stovetop) && !needs(Equipment.oven)
          ? Difficulty.easy
          : method.length <= 5
              ? Difficulty.medium
              : Difficulty.hard;

  List<String> get tags => [
        ...meals,
        if (category != EquipmentCategory.unknown) category.label.toLowerCase(),
        if (vegan ?? false) 'vegan' else if (vegetarian ?? false) 'vegetarian',
        if ((proteinGrams ?? 0) >= highProteinGrams) 'high protein',
        if (passiveMinutes case final wait? when wait >= 240) 'make ahead',
      ];

  /// Protein per serving that earns the "high protein" tag. This is our own
  /// cutoff for sorting meals, not a nutrition-label claim.
  static const highProteinGrams = 25;

  /// Names of the tools needed, such as "Microwave" or "Oven or Air fryer".
  List<String> get equipmentLabels => [
        for (final group in requiredEquipment)
          group.map((e) => e.label).join(' or '),
      ];

  /// Whether a student who owns [owned] can make this recipe. Without a
  /// fridge, food that has to stay cold is out: the rest of the package would
  /// spoil.
  ///
  /// Null means unknown: the recipe does not list its equipment, so it must
  /// never be recommended as a match.
  bool? canMakeWith(Set<Equipment> owned) =>
      category == EquipmentCategory.unknown
          ? null
          : requiredEquipment.every((group) => group.any(owned.contains)) &&
              (needsColdStorage == false || owned.contains(Equipment.fridge));

  String? get videoId {
    final uri = Uri.tryParse(videoUrl ?? '');
    if (uri == null) return null;
    if (uri.host.contains('youtu.be')) return uri.pathSegments.firstOrNull;
    return uri.queryParameters['v'];
  }

  String? get videoThumbnailUrl => videoId == null
      ? null
      : 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
}
