import '../../data/bb_state.dart';
import '../../data/models.dart';
import '../../recommend/food_option.dart';

/// The filters on Home. A fact that is unknown never passes a filter on it.
enum FoodFilter {
  under3('Under \$3'),
  under5('Under \$5'),
  under10('Under \$10'),
  openNow('Open now'),
  highProtein('High protein'),
  vegetarian('Vegetarian'),
  vegan('Vegan'),
  shortWalk('5 min walk or less'),
  indoorSeating('Indoor seating'),
  microwaveOnly('Microwave only'),
  under15('Under 15 minutes');

  const FoodFilter(this.label);
  final String label;

  bool allows(FoodOption o, BBAppState state) => switch (this) {
        under3 => (o.price ?? 99) < 3,
        under5 => (o.price ?? 99) < 5,
        under10 => (o.price ?? 99) < 10,
        openNow => o.venue != null && state.openNow(o.venue!).open,
        highProtein => (o.protein ?? 0) >= Recipe.highProteinGrams,
        vegetarian => o.recipe?.vegetarian ?? false,
        vegan => o.recipe?.vegan ?? false,
        shortWalk => o.venue != null && o.walkFrom(state.home) <= 5,
        indoorSeating => o.venue?.indoorSeating ?? false,
        microwaveOnly => o.recipe
                ?.canMakeWith(const {Equipment.microwave, Equipment.fridge}) ??
            false,
        under15 => (o.minutes ?? 99) < 15,
      };
}
