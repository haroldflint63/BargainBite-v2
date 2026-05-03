import 'package:flutter/material.dart';

import 'models.dart';

/// On-campus CSUN dining locations only. Distances are walking minutes
/// from the Oviatt Library steps; brand colors mirror real signage.
class SampleData {
  SampleData._();

  static const List<Store> stores = [
    Store(
      id: 'matador_mercado',
      name: 'Matador Mercado',
      emoji: '🌶️',
      distanceMiles: 0.05,
      brandColor: Color(0xFFCE1126),
      lat: 34.2392,
      lng: -118.5293,
    ),
    Store(
      id: 'usu_food_court',
      name: 'USU Food Court',
      emoji: '🥡',
      distanceMiles: 0.08,
      brandColor: Color(0xFF8E44AD),
      lat: 34.2391,
      lng: -118.5288,
    ),
    Store(
      id: 'freudian_sip',
      name: 'Freudian Sip',
      emoji: '☕',
      distanceMiles: 0.06,
      brandColor: Color(0xFF6F4E37),
      lat: 34.2398,
      lng: -118.5297,
    ),
    Store(
      id: 'geronimos',
      name: "Geronimo's",
      emoji: '🌮',
      distanceMiles: 0.10,
      brandColor: Color(0xFFE67E22),
      lat: 34.2404,
      lng: -118.5285,
    ),
    Store(
      id: 'arbor_grill',
      name: 'Arbor Grill',
      emoji: '🍔',
      distanceMiles: 0.12,
      brandColor: Color(0xFF2E7D32),
      lat: 34.2380,
      lng: -118.5276,
    ),
    Store(
      id: 'sierra_marketplace',
      name: 'Sierra Marketplace',
      emoji: '🛒',
      distanceMiles: 0.14,
      brandColor: Color(0xFF1565C0),
      lat: 34.2371,
      lng: -118.5301,
    ),
  ];

  static Store store(String id) => stores.firstWhere((s) => s.id == id);

  static final List<Deal> deals = [
    Deal(
      id: 'mercado_burrito',
      name: 'Bean & Rice Burrito',
      emoji: '🌯',
      store: store('matador_mercado'),
      price: 4.25,
      regularPrice: 5.50,
      servings: 1,
      calories: 720,
      proteinGrams: 22,
      badges: [DealBadge.cheapestNearby, DealBadge.bestValue],
      aiReasoning:
          'Cheapest hot meal on campus. Skip the chips combo and you save '
          '\$2.40 — you barely notice it.',
      alternatives: [
        "Geronimo's taco plate: \$6.95",
        'USU rice bowl: \$8.50',
      ],
    ),
    Deal(
      id: 'mercado_eggs',
      name: 'Breakfast Eggs Plate',
      emoji: '🍳',
      store: store('matador_mercado'),
      price: 3.95,
      servings: 1,
      calories: 540,
      proteinGrams: 28,
      badges: [DealBadge.highProtein, DealBadge.cheapestNearby],
      aiReasoning:
          '28g protein for under \$4 — best protein-per-dollar of any on-campus '
          'breakfast.',
    ),
    Deal(
      id: 'usu_rice_bowl',
      name: 'Teriyaki Chicken Bowl',
      emoji: '🍱',
      store: store('usu_food_court'),
      price: 8.50,
      regularPrice: 10.50,
      servings: 1,
      calories: 780,
      proteinGrams: 42,
      badges: [DealBadge.highProtein, DealBadge.bestValue],
      aiReasoning:
          'Largest portion in the USU. 42g protein keeps you full through a '
          '3-hour lab.',
      storeBrandSwap: 'Add brown rice +\$0 — stays at \$8.50',
    ),
    Deal(
      id: 'freudian_drip',
      name: 'Drip Coffee 16 oz',
      emoji: '☕',
      store: store('freudian_sip'),
      price: 2.25,
      regularPrice: 3.10,
      servings: 1,
      calories: 5,
      proteinGrams: 0,
      badges: [DealBadge.cheapestNearby],
      aiReasoning:
          "Cheapest caffeine on campus. Reusable cup gets you another 25¢ off.",
    ),
    Deal(
      id: 'geronimos_taco',
      name: 'Two-Taco Plate',
      emoji: '🌮',
      store: store('geronimos'),
      price: 6.95,
      servings: 1,
      calories: 680,
      proteinGrams: 32,
      badges: [DealBadge.bestValue, DealBadge.highProtein],
      aiReasoning:
          'Two protein tacos + rice + beans. Best calorie-per-dollar lunch '
          'between Sierra and the USU.',
    ),
    Deal(
      id: 'arbor_burger',
      name: 'Matador Burger Combo',
      emoji: '🍔',
      store: store('arbor_grill'),
      price: 9.25,
      regularPrice: 11.50,
      servings: 1,
      calories: 980,
      proteinGrams: 36,
      badges: [DealBadge.bulkDeal],
      bulkSavings: 2.25,
      aiReasoning:
          'Combo bundles fries + drink for \$2.25 less than buying separately. '
          'Worth it if you would buy a drink anyway.',
    ),
    Deal(
      id: 'sierra_yogurt',
      name: 'Greek Yogurt Cup',
      emoji: '🥛',
      store: store('sierra_marketplace'),
      price: 2.79,
      servings: 1,
      calories: 150,
      proteinGrams: 17,
      badges: [DealBadge.highProtein, DealBadge.bestValue],
      aiReasoning:
          '17g protein for \$2.79 — pair with the Sierra banana for a '
          '\$3 breakfast that beats every meal-plan add-on.',
    ),
    Deal(
      id: 'sierra_banana',
      name: 'Banana',
      emoji: '🍌',
      store: store('sierra_marketplace'),
      price: 0.59,
      servings: 1,
      calories: 105,
      proteinGrams: 1,
      badges: [DealBadge.cheapestNearby],
      aiReasoning:
          'Cheapest fruit on campus. Buy two, eat one before class, save one '
          'for after.',
    ),
  ];

  static List<Meal> sampleMeals() => [
        Meal(
          name: 'Power Breakfast',
          emoji: '🍳',
          deals: [deals[1], deals[6]],
          prepMinutes: 0,
        ),
        Meal(
          name: 'Coffee + Banana',
          emoji: '☕',
          deals: [deals[3], deals[7]],
          prepMinutes: 0,
        ),
        Meal(
          name: 'Lunch on a Budget',
          emoji: '🌯',
          deals: [deals[0]],
          prepMinutes: 0,
        ),
        Meal(
          name: 'Post-Class Refuel',
          emoji: '🌮',
          deals: [deals[4]],
          prepMinutes: 0,
        ),
      ];
}
