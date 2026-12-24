import 'package:flutter/material.dart';

import 'models.dart';

/// On-campus CSUN dining locations only. Distances are walking minutes
/// from the University Library steps; brand colors mirror real signage.
class SampleData {
  SampleData._();

  static const List<Store> stores = [
    Store(
      id: 'matador_mercado',
      name: 'Matador Mercado',
      emoji: '🌶️',
      distanceMiles: 0.05,
      brandColor: Color(0xFFCE1126),
      lat: 34.23910,
      lng: -118.52790,
    ),
    Store(
      id: 'usu_food_court',
      name: 'USU Food Court',
      emoji: '🥡',
      distanceMiles: 0.08,
      brandColor: Color(0xFF8E44AD),
      lat: 34.23950,
      lng: -118.52840,
    ),
    Store(
      id: 'freudian_sip',
      name: 'Freudian Sip',
      emoji: '☕',
      distanceMiles: 0.06,
      brandColor: Color(0xFF6F4E37),
      lat: 34.24028,
      lng: -118.52866,
    ),
    Store(
      id: 'geronimos',
      name: "Geronimo's",
      emoji: '🌮',
      distanceMiles: 0.10,
      brandColor: Color(0xFFE67E22),
      lat: 34.24288,
      lng: -118.52780,
    ),
    Store(
      id: 'arbor_grill',
      name: 'Arbor Grill',
      emoji: '🍔',
      distanceMiles: 0.12,
      brandColor: Color(0xFF2E7D32),
      lat: 34.23960,
      lng: -118.52720,
    ),
    Store(
      id: 'sierra_marketplace',
      name: 'Sierra Marketplace',
      emoji: '🛒',
      distanceMiles: 0.14,
      brandColor: Color(0xFF1565C0),
      lat: 34.23843,
      lng: -118.52688,
    ),
  ];

  static Store store(String id) => stores.firstWhere((s) => s.id == id);

  static final List<Deal> deals = [
    Deal(
      id: 'mercado_burrito',
      name: 'Bean & Rice Burrito',
      emoji: '🌯',
      imageUrl:
          'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=400&q=80',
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
      imageUrl:
          'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=400&q=80',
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
      imageUrl:
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=400&q=80',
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
      imageUrl:
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=400&q=80',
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
      imageUrl:
          'https://images.unsplash.com/photo-1565299585323-38d6b0865b47?w=400&q=80',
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
      imageUrl:
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400&q=80',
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
      imageUrl:
          'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=400&q=80',
      store: store('sierra_marketplace'),
      price: 2.79,
      servings: 1,
      calories: 150,
      proteinGrams: 17,
      badges: [DealBadge.highProtein, DealBadge.bestValue],
      aiReasoning: '17g protein for \$2.79 — pair with the Sierra banana for a '
          '\$3 breakfast that beats every meal-plan add-on.',
    ),
    Deal(
      id: 'sierra_banana',
      name: 'Banana',
      emoji: '🍌',
      imageUrl:
          'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=400&q=80',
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
