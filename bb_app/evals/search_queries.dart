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
