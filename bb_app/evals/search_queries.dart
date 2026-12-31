import 'package:bb_app/v2/data/recipe.dart';

/// Search requests with the recipes that answer them.
///
/// The developer wrote these and chose the answers by reading the recipe list,
/// before running any search. They test our 100 recipes only. They are not
/// requests from real students.
const searchQueries = <String, Set<String>>{
  // Words that are in the recipe.
  'tuna melt': {'mw_tuna_melt'},
  'kimchi fried rice': {'st_kimchi_rice'},
  'banana pancakes': {'st_banana_pancakes'},
  'greek salad': {'greek_salad_box'},
  'mac and cheese': {'mw_mac_cheese'},
  'chia pudding': {'chia_pudding'},
  'stuffed peppers': {'ov_stuffed_peppers'},
  'hummus': {'hummus_veggie_wrap', 'blender_hummus_plate'},
  'quesadilla': {'mw_quesadilla', 'af_quesadilla', 'st_mushroom_quesadilla'},
  'salmon': {'salmon_crackers', 'af_salmon', 'ov_salmon_sweet_potato'},
  // Other words for the same thing.
  'shakshuka': {'st_shakshuka'},
  'garbanzo beans': {
    'chickpea_salad', 'st_chickpea_curry', 'af_chickpeas', 'r_rice_bowl',
    'st_pasta_e_ceci', 'kettle_couscous', 'kettle_curry_lentil_cup',
    'couscous_soak', 'greek_salad_box', //
  },
  'mashed spuds': {'kettle_mash'},
  'minestrone': {'st_bean_soup_kidney'},
  'daal': {'mw_lentil_dal'},
  'porridge': {
    'kettle_oatmeal', 'mw_oatmeal_blueberry', 'rc_oat_apple',
    'r_overnight_oats', 'apple_overnight_oats', 'tropical_oat_cup', //
  },
  'tabbouleh': {'kettle_bulgur_tabbouleh'},
  'french fries but healthier': {'af_potato_wedges'},
  'veggie burger': {'st_black_bean_burgers'},
  'milkshake': {
    'blender_pb_dates', 'r_smoothie', 'strawberry_tofu_smoothie',
    'berry_oat_smoothie', 'green_mango_smoothie', //
  },
  // A need instead of a dish.
  'cold soup for a hot day': {'blender_gazpacho'},
  'something sweet with chocolate': {
    'mw_smores_graham', 'chia_pudding', 'trail_mix', //
  },
  'indian food': {
    'mw_lentil_dal', 'st_chickpea_curry', 'kettle_curry_lentil_cup', //
  },
  'mexican dinner': {
    'st_turkey_tacos', 'mw_chicken_burrito_bowl', 'r_protein_burrito',
    'mw_quesadilla', 'af_quesadilla', 'st_mushroom_quesadilla', //
  },
  'italian comfort food': {
    'ov_baked_ziti', 'st_spaghetti_lentil', 'st_pasta_e_ceci',
    'mw_pesto_pasta_peas', 'ov_zucchini_pizza', 'mw_pizza_pita',
    'st_bean_soup_kidney', 'caprese_pita', //
  },
  'asian noodles': {
    'kettle_miso_noodles', 'kettle_peanut_ramen', 'r_ramen_upgrade',
    'st_peanut_noodles', //
  },
  'hot soup when I am sick': {
    'mw_soup_beans_greens', 'kettle_tomato_couscous_soup', 'st_potato_soup',
    'st_bean_soup_kidney', 'kettle_miso_noodles', 'r_ramen_upgrade', //
  },
  'fish for dinner': {'af_salmon', 'ov_salmon_sweet_potato'},
  'breakfast I can make the night before': {
    'r_overnight_oats', 'apple_overnight_oats', 'chia_pudding',
    'ov_oat_bars', 'pb_oat_bites', //
  },
  'finger food to share while watching a game': {
    'black_bean_corn_salsa', 'ov_zucchini_pizza', 'blender_hummus_plate',
    'mw_smores_graham', 'af_potato_wedges', 'trail_mix', 'mw_pizza_pita',
    'mw_quesadilla', 'af_quesadilla', //
  },
  'eggs in the microwave': {
    'r_mug_eggs', 'mw_breakfast_taco', 'mw_egg_fried_rice', //
  },
  'only have a kettle': {
    'kettle_couscous', 'kettle_oatmeal', 'kettle_mash', 'kettle_miso_noodles',
    'kettle_bulgur_tabbouleh', 'kettle_tomato_couscous_soup',
    'kettle_peanut_ramen', 'kettle_curry_lentil_cup', 'r_ramen_upgrade', //
  },
  'big batch to feed roommates': {
    'st_beef_bean_chili', 'st_bean_soup_kidney', 'ov_baked_ziti',
    'ov_sheet_chicken', 'st_potato_soup', 'st_spaghetti_lentil', //
  },
  'red meat': {'st_beef_bean_chili'},
  'vegan smoothie': {'green_mango_smoothie', 'strawberry_tofu_smoothie'},
  'baked dessert in a cup': {'mw_mug_banana_cake'},
  'use up canned black beans': {
    'black_bean_corn_salsa', 'mw_sweet_potato', 'st_black_bean_burgers',
    'mw_chili', 'r_protein_burrito', 'rc_chicken_rice',
    'mw_chicken_burrito_bowl',
    'ov_stuffed_peppers', //
  },
  'crunchy snack without cooking': {
    'trail_mix', 'apple_pb_stack', 'salmon_crackers', //
  },
  'stir fry with chicken': {'st_chicken_stirfry'},
  'pizza': {'mw_pizza_pita', 'ov_zucchini_pizza'},
};

/// Requests that rule something out, and how to tell that a recipe breaks one.
///
/// The developer wrote these before trying any of them.
final exclusionQueries = <String, bool Function(Recipe r)>{
  'soup without a stove': _needs(Equipment.stovetop),
  'something warm without a stove': _needs(Equipment.stovetop),
  'I have no fridge': _needs(Equipment.fridge),
  'lunch without a microwave': _needs(Equipment.microwave),
  'dinner, no oven': _needs(Equipment.oven),
  "I don't have a blender, something fruity": _needs(Equipment.blender),
  'dinner without cooking': _heated,
  'no peanuts': _lists({Allergen.peanuts}),
  'snack with no nuts': _lists({Allergen.peanuts, Allergen.treenuts}),
  'breakfast without eggs': _lists({Allergen.egg}),
  'pasta without cheese': _lists({Allergen.milk}),
  'dairy-free breakfast': _lists({Allergen.milk}),
  'gluten-free lunch': _lists({Allergen.wheat}),
  "noodles, I'm allergic to soy": _lists({Allergen.soy}),
  'chili without beef': _has('beef'),
  'rice bowl with no chicken': _has('chicken'),
  'smoothie without banana': _has('banana'),
  'a burrito with no black beans': _has('black beans'),
  'meatless dinner': (r) => r.vegetarian != true,
  'vegan dinner': _notVegan,
};

/// 60 more, which a language model wrote after the code that reads requests was
/// finished. The developer decided by hand what each of them rules out.
///
/// On the first run, on December 30, 2026, the code read 56 of them correctly.
/// "Can't cook", "don't cook", "toaster oven" and "waffle iron" were added since.
final unseenExclusionQueries = <String, bool Function(Recipe r)>{
  'No blender, looking for quick smoothies.': _needs(Equipment.blender),
  'I only have a microwave, what can I make?':
      _needsMoreThan({Equipment.microwave}),
  'Without a stove, need microwaveable meals.': _needs(Equipment.stovetop),
  "I don't have a food processor, any easy prep recipes?": _never,
  'No fridge, what can I store in a cooler?': _needs(Equipment.fridge),
  'I only have a toaster oven, what dishes fit?':
      _needsMoreThan({Equipment.oven}),
  'I lack a slow cooker, want something fast.': _never,
  'No oven, need recipes that use just a skillet.': _needs(Equipment.oven),
  "I don't have a rice cooker, any rice recipes?": _needs(Equipment.riceCooker),
  'No deep fryer, looking for fried alternatives.': _never,
  'I only have a kettle, what can I cook with boiling water?':
      _needsMoreThan({Equipment.kettle}),
  'No dishwasher, want low-cleanup recipes.': _never,
  'I lack a pressure cooker, what are alternatives?': _never,
  'No ice cream maker, need non-dairy desserts.': _lists({Allergen.milk}),
  'I only have a waffle iron, can I make pancakes?': _needsMoreThan({}),
  "I'm gluten free, need a wheat-free pizza.": _lists({Allergen.wheat}),
  'I have nut allergy, any nut-free desserts?':
      _lists({Allergen.peanuts, Allergen.treenuts}),
  'Lactose intolerant, looking for dairy-free ice cream.':
      _lists({Allergen.milk}),
  'Soy allergy, want soy-free stir fry.': _lists({Allergen.soy}),
  "I can't eat shellfish, need seafood-free options.":
      _lists({Allergen.fish, Allergen.shellfish}),
  'Egg allergy, need egg-free breakfast ideas.': _lists({Allergen.egg}),
  "I'm vegan, looking for plant-based protein meals.": _notVegan,
  'I have lactose intolerance, craving a cheese-free burger.':
      _lists({Allergen.milk}),
  "I can't eat peanuts, any peanut-free snacks?": _lists({Allergen.peanuts}),
  'Soy-free, need tofu alternatives.': _lists({Allergen.soy}),
  "I'm allergic to mushrooms, need mushroom-free dishes.": _has('mushroom'),
  'No dairy, want lactose-free smoothies.': _lists({Allergen.milk}),
  'I have celiac disease, need a gluten-free pasta.': _lists({Allergen.wheat}),
  "I can't eat sesame, looking for sesame-free sauces.":
      _lists({Allergen.sesame}),
  'I have lactose intolerance, want a dairy-free pizza.':
      _lists({Allergen.milk}),
  "I don't like broccoli, what else can I have?": _has('broccoli'),
  'I hate onions, need onion-free soup.': _has('onion'),
  "I can't eat pork, find pork-free recipes.": _has('pork'),
  "I don't eat eggs, need egg-free omelets.": _lists({Allergen.egg}),
  'I dislike cilantro, want a cilantro-free taco.': _has('cilantro'),
  'I refuse to eat fish, need fish-free dishes.': _lists({Allergen.fish}),
  "I don't like spinach, find spinach-free salads.": _has('spinach'),
  "I don't eat beef, need beef-free meals.": _has('beef'),
  'I hate garlic, what are garlic-free recipes?': _has('garlic'),
  "I don't like tomatoes, need tomato-free pasta.": _has('tomato'),
  'I refuse to eat dairy, want non-dairy cheese options.':
      _lists({Allergen.milk}),
  "I don't want chicken, need chicken-free dinner.": _has('chicken'),
  'I dislike olives, find olive-free Mediterranean plates.': _has('olive'),
  "I won't eat dairy, want lactose-free desserts.": _lists({Allergen.milk}),
  'I avoid red meat, need red meat-free recipes.': _has('beef'),
  "I'm on keto, but don't want to cook, any quick keto snacks?": _heated,
  "I don't want to cook, just need a grab-and-go lunch.": _heated,
  "I'm following a plant-based diet, but don't want to prep meals.": _notVegan,
  'I hate cooking, need a 5-minute meal.': _heated,
  "I want a low-carb dinner but don't want to cook.": _heated,
  "I don't have time to cook, need instant meals.": _never,
  "I don't want to spend time cooking, looking for microwave dinners.": _never,
  "I'm on a calorie-restricted diet and can't cook, what can I do?": _heated,
  "I don't like cooking, want ready-made vegan options.": (r) =>
      _notVegan(r) || _heated(r),
  "I have a busy schedule, need meals that don't require cooking.": _heated,
  "I'm on a paleo diet, but I don't want to cook, any ideas?": _heated,
  'I hate cooking, need a no-fuss breakfast.': _heated,
  "I want a meal that doesn't need any cooking but is healthy.": _heated,
  "I don't cook, but want a low-fat dinner.": _heated,
  "I'm trying a no-cook diet, any suggestions?": _heated,
};

bool _never(Recipe r) => false;

bool _heated(Recipe r) => r.heated ?? true;

bool _notVegan(Recipe r) => r.vegan != true;

bool Function(Recipe r) _needs(Equipment tool) =>
    _needsMoreThan({...Equipment.values}..remove(tool));

bool Function(Recipe r) _needsMoreThan(Set<Equipment> owned) =>
    (r) => r.canMakeWith(owned) != true;

bool Function(Recipe r) _lists(Set<Allergen> allergens) =>
    (r) => (r.allergens ?? Allergen.values).any(allergens.contains);

bool Function(Recipe r) _has(String food) =>
    (r) => r.ingredients.any((i) => i.toLowerCase().contains(food));
