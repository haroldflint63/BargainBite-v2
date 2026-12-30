import 'csun_data.dart';
import 'models.dart';

/// Example menu items, for showing what the app does.
///
/// CSUN publishes no price list that an app can read, so these prices, calories
/// and protein figures are made up. Every screen that shows them says so.
class SampleData {
  SampleData._();

  static const notice =
      'Example prices. Check the venue menu before you order.';

  static final List<Store> stores = [
    _store('matador_mercado', 'mercado-usu', 'Matador Mercado (USU)', '🛒'),
    _store('usu_food_court', 'wild-blue', 'Wild Blue (Sierra Center)', '🍱'),
    _store('freudian_sip', 'freudian-library', 'Freudian Sip (Library)', '☕'),
    _store('geronimos', 'pueblo', 'Pueblo (Sierra Center)', '🌮'),
    _store('arbor_grill', 'arbor-grill', 'The Arbor Grill', '🍔'),
    _store('sierra_marketplace', 'mercado-sierra',
        'Matador Mercado (Sierra Center)', '🛒'),
  ];

  /// [id] is the store id that saved deals use.
  static Store _store(String id, String venueId, String name, String emoji) {
    final venue = CsunDining.byId(venueId);
    return Store(
      id: id,
      venueId: venueId,
      name: name,
      emoji: emoji,
      brandColor: venue.color,
      lat: venue.lat,
      lng: venue.lng,
    );
  }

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
          'The lowest price among the filling example meals. Skipping a combo '
          'keeps it under \$5.',
      alternatives: [
        'Two-Taco Plate: \$6.95',
        'Teriyaki Chicken Bowl: \$8.50',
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
          '28 g of protein for \$3.95, the most protein per dollar in the example '
          'list.',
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
      aiReasoning: '42 g of protein, the most in the example list.',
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
      aiReasoning: 'The lowest price for a hot drink in the example list.',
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
          'Two tacos with rice and beans, with 32 g of protein for \$6.95.',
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
          'The combo costs \$2.25 less than its example items bought one by one. '
          'It is only a saving if you want the drink.',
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
      aiReasoning:
          '17 g of protein for \$2.79. Add a banana to make it breakfast.',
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
      aiReasoning: 'The lowest price in the example list.',
    ),
  ];

  /// The schedule a new student sees until they enter their own.
  static const List<ClassBlock> schedule = [
    ClassBlock(
      id: 'c1',
      label: 'COMP 110',
      day: 0,
      startHour: 9,
      endHour: 11,
      location: CampusBuilding.jacarandaHall,
    ),
    ClassBlock(
      id: 'c2',
      courseId: 'math150',
      label: 'MATH 150',
      day: 0,
      startHour: 13,
      endHour: 14,
      location: CampusBuilding.liveOakHall,
    ),
    ClassBlock(
      id: 'c3',
      label: 'PHIL 230',
      day: 1,
      startHour: 10,
      endHour: 12,
      location: CampusBuilding.sierraTower,
    ),
    ClassBlock(
      id: 'c4',
      label: 'COMP 110 Lab',
      day: 2,
      startHour: 9,
      endHour: 12,
      location: CampusBuilding.jacarandaHall,
    ),
    ClassBlock(
      id: 'c5',
      courseId: 'math150',
      label: 'MATH 150',
      day: 3,
      startHour: 13,
      endHour: 14,
      location: CampusBuilding.liveOakHall,
    ),
    ClassBlock(
      id: 'c6',
      label: 'ENGL 115',
      day: 4,
      startHour: 11,
      endHour: 12,
      location: CampusBuilding.sierraHall,
    ),
  ];
}
