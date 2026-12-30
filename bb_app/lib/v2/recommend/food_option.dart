import '../data/csun_data.dart';
import '../data/models.dart';

/// Something the student could eat: a recipe or a campus menu item.
class FoodOption {
  FoodOption.recipe(Recipe this.recipe)
      : deal = null,
        venue = null;

  FoodOption.deal(Deal this.deal)
      : recipe = null,
        venue = CsunDining.byId(deal.store.venueId);

  final Recipe? recipe;
  final Deal? deal;
  final CsunVenue? venue;

  static const _heats = {
    Equipment.microwave,
    Equipment.kettle,
    Equipment.riceCooker,
    Equipment.airFryer,
    Equipment.stovetop,
    Equipment.oven,
  };

  String get id => recipe?.id ?? deal!.id;
  String get name => recipe?.name ?? deal!.name;
  bool get cooked => recipe != null;

  /// Null when the recipe does not list a cost.
  double? get price => recipe == null ? deal!.price : recipe!.estimatedCost;
  int? get protein =>
      recipe == null ? deal!.proteinGrams : recipe!.proteinGrams;
  int? get calories => recipe == null ? deal!.calories : recipe!.calories;

  /// Minutes to make it, or to order and collect it. Food that chills for
  /// hours is made the night before, so that time does not count.
  int? get minutes => recipe == null
      ? venue!.minutesToServe
      : recipe!.minutes == null
          ? null
          : recipe!.minutes! +
              ((recipe!.passiveMinutes ?? 0) < 240
                  ? recipe!.passiveMinutes ?? 0
                  : 0);

  /// Whether it is heated. Null for menu items, which do not say.
  bool? get warm =>
      recipe?.requiredEquipment.any((g) => g.any(_heats.contains));

  /// Minutes on foot from [building]. Cooking needs no walk to a venue.
  int walkFrom(CampusBuilding building) => venue?.walkFrom(building) ?? 0;
}
