import 'csun_data.dart';
import 'models.dart';

/// Example menu items, for showing what the app does.
///
/// CSUN publishes no price list that an app can read, so these prices, calories
/// and protein figures are made up. Every screen that shows them says so.
class SampleData {
  SampleData._();

  static const notice =
      'These prices are examples. Check the menu before you order.';

  /// The ids are the ones that deals in the database use.
  static const stores = [
    Store(
      id: 'matador_mercado',
      venueId: 'mercado-usu',
      name: 'Matador Mercado (USU)',
    ),
    Store(
      id: 'usu_food_court',
      venueId: 'wild-blue',
      name: 'Wild Blue (Sierra Center)',
    ),
    Store(
      id: 'freudian_sip',
      venueId: 'freudian-library',
      name: 'Freudian Sip (Library)',
    ),
    Store(
      id: 'geronimos',
      venueId: 'pueblo',
      name: 'Pueblo (Sierra Center)',
    ),
    Store(
      id: 'arbor_grill',
      venueId: 'arbor-grill',
      name: 'The Arbor Grill',
    ),
    Store(
      id: 'sierra_marketplace',
      venueId: 'mercado-sierra',
      name: 'Matador Mercado (Sierra Center)',
    ),
  ];

  static Store store(String id) => stores.firstWhere((s) => s.id == id);

  static final List<Deal> deals = [
    Deal(
      id: 'mercado_burrito',
      name: 'Bean & Rice Burrito',
      imageUrl:
          'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=400&q=80',
      store: store('matador_mercado'),
      price: 4.25,
      regularPrice: 5.50,
      calories: 720,
      proteinGrams: 22,
      note:
          'The lowest price among the filling example meals. Skipping a combo '
          'keeps it under \$5.',
    ),
    Deal(
      id: 'mercado_eggs',
      name: 'Breakfast Eggs Plate',
      imageUrl:
          'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=400&q=80',
      store: store('matador_mercado'),
      price: 3.95,
      calories: 540,
      proteinGrams: 28,
      note:
          '28 g of protein for \$3.95, the most protein per dollar in the example '
          'list.',
    ),
    Deal(
      id: 'usu_rice_bowl',
      name: 'Teriyaki Chicken Bowl',
      imageUrl:
          'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=400&q=80',
      store: store('usu_food_court'),
      price: 8.50,
      regularPrice: 10.50,
      calories: 780,
      proteinGrams: 42,
      note: '42 g of protein, the most in the example list.',
    ),
    Deal(
      id: 'freudian_drip',
      name: 'Drip Coffee 16 oz',
      imageUrl:
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=400&q=80',
      store: store('freudian_sip'),
      price: 2.25,
      regularPrice: 3.10,
      calories: 5,
      proteinGrams: 0,
      note: 'The lowest price for a hot drink in the example list.',
    ),
    Deal(
      id: 'geronimos_taco',
      name: 'Two-Taco Plate',
      imageUrl:
          'https://images.unsplash.com/photo-1565299585323-38d6b0865b47?w=400&q=80',
      store: store('geronimos'),
      price: 6.95,
      calories: 680,
      proteinGrams: 32,
      note: 'Two tacos with rice and beans, with 32 g of protein for \$6.95.',
    ),
    Deal(
      id: 'arbor_burger',
      name: 'Matador Burger Combo',
      imageUrl:
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400&q=80',
      store: store('arbor_grill'),
      price: 9.25,
      regularPrice: 11.50,
      calories: 980,
      proteinGrams: 36,
      note:
          'The combo costs \$2.25 less than its example items bought one by one. '
          'It is only a saving if you want the drink.',
    ),
    Deal(
      id: 'sierra_yogurt',
      name: 'Greek Yogurt Cup',
      imageUrl:
          'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=400&q=80',
      store: store('sierra_marketplace'),
      price: 2.79,
      calories: 150,
      proteinGrams: 17,
      note: '17 g of protein for \$2.79. Add a banana to make it breakfast.',
    ),
    Deal(
      id: 'sierra_banana',
      name: 'Banana',
      imageUrl:
          'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=400&q=80',
      store: store('sierra_marketplace'),
      price: 0.59,
      calories: 105,
      proteinGrams: 1,
      note: 'The lowest price in the example list.',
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
