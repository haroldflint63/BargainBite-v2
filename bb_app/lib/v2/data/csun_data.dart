import 'dart:ui' show Color;

import 'campus_walks.g.dart';

export 'campus_walks.g.dart' show CampusBuilding;

/// Building names that older versions of the app saved.
const _renamedBuildings = {
  'matadorBookstore': CampusBuilding.bookstoreComplex,
  'matadome': CampusBuilding.redwoodHall,
};

/// Finds a building by its saved name, including names no longer in use.
CampusBuilding? campusBuildingNamed(Object? name) =>
    CampusBuilding.values.asNameMap()[name] ?? _renamedBuildings[name];

/// [hour] on a 12-hour clock, for example "2 PM".
String formatHour(int hour) => formatMinute(hour * 60);

/// Minutes after midnight on a 12-hour clock: "2 PM" or "2:30 PM".
String formatMinute(int minute) {
  final hour = minute ~/ 60 % 24;
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  final past = minute % 60;
  return '$twelve${past == 0 ? '' : ':${past.toString().padLeft(2, '0')}'} '
      '${hour < 12 ? 'AM' : 'PM'}';
}

/// A day and a time: "Thu 12/31, 9 PM".
String formatMoment(DateTime t) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${days[t.weekday - 1]} ${t.month}/${t.day}, '
      '${formatMinute(t.hour * 60 + t.minute)}';
}

/// A walk in feet up to a tenth of a mile, and in miles from there.
String formatDistance(double meters) {
  final miles = meters / 1609.344;
  return miles < 0.1
      ? '${(meters / 0.3048 / 50).round() * 50} ft'
      : '${miles.toStringAsFixed(1)} mi';
}

/// Minutes on foot between two buildings, along mapped paths.
int walkMinutes(CampusBuilding a, CampusBuilding b) =>
    walkMinutesBetween(a.name, b.name);

/// Like [walkMinutes], for building names and venue ids.
int walkMinutesBetween(String a, String b) =>
    walkingMinutes[walkingStops.indexOf(a)][walkingStops.indexOf(b)];

/// A place to eat on campus.
///
/// Names and positions come from the CSUN dining page. CSUN publishes no price
/// list or machine-readable hours, so [avgPrice] and the hours are planning
/// estimates and the screens say so.
class CsunVenue {
  const CsunVenue({
    required this.id,
    required this.name,
    required this.kind,
    required this.location,
    required this.openHour,
    required this.closeHour,
    required this.avgPrice,
    required this.minutesToServe,
    required this.tags,
    required this.color,
    required this.lat,
    required this.lng,
    this.hoursSource = 'Planning estimate',
    this.acceptsDiningDollars = true,
    this.indoorSeating = false,
  });

  final String id;
  final String name;
  final String kind;
  final CampusBuilding location;
  final int openHour;
  final int closeHour;
  final double avgPrice;
  final bool acceptsDiningDollars;

  /// Time to order, collect and eat.
  final int minutesToServe;
  final List<String> tags;
  final Color color;
  final double lat;
  final double lng;
  final String hoursSource;

  /// True when the venue is inside a building with shared seating.
  final bool indoorSeating;

  bool isOpenAt(int hour) => hour >= openHour && hour < closeHour;

  int walkFrom(CampusBuilding building) =>
      walkMinutesBetween(building.name, id);

  String get menuUrl => 'https://dineoncampus.com/csun/whats-on-the-menu';
}

class CsunDining {
  static const officialPage =
      'https://m.csun.edu/student_redesigned_2024/mobile_redesign_student_2024/_/id_dining';

  static const _coffee = Color(0xFF6B3F22);
  static const _market = Color(0xFF1D4ED8);

  static const venues = <CsunVenue>[
    CsunVenue(
      id: 'gmos',
      name: "G'mos",
      kind: 'Dining hall',
      location: CampusBuilding.housingNorth,
      openHour: 7,
      closeHour: 21,
      avgPrice: 12,
      minutesToServe: 35,
      tags: ['protein', 'hot meals', 'salad bar'],
      color: Color(0xFFC2410C),
      lat: 34.24963,
      lng: -118.52386,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'bamboo-terrace',
      name: 'Bamboo Terrace',
      kind: 'Asian',
      location: CampusBuilding.housingNorth,
      openHour: 11,
      closeHour: 21,
      avgPrice: 11,
      minutesToServe: 20,
      tags: ['protein', 'rice'],
      color: Color(0xFF166534),
      lat: 34.24960,
      lng: -118.52388,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'arbor-grill',
      name: 'The Arbor Grill',
      kind: 'Burgers',
      location: CampusBuilding.sagebrushHall,
      openHour: 9,
      closeHour: 20,
      avgPrice: 9.5,
      minutesToServe: 18,
      tags: ['protein', 'grill'],
      color: Color(0xFF2E7D32),
      lat: 34.24116,
      lng: -118.52974,
    ),
    CsunVenue(
      id: 'arbor-market',
      name: 'The Arbor Market',
      kind: 'Market',
      location: CampusBuilding.sagebrushHall,
      openHour: 8,
      closeHour: 18,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['snack', 'grab-go'],
      color: _market,
      lat: 34.24123,
      lng: -118.52971,
    ),
    CsunVenue(
      id: 'freudian-arbor',
      name: 'Freudian Sip at Arbor Court',
      kind: 'Coffee',
      location: CampusBuilding.sagebrushHall,
      openHour: 7,
      closeHour: 18,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['coffee', 'snack'],
      color: _coffee,
      lat: 34.24111,
      lng: -118.52969,
    ),
    CsunVenue(
      id: 'freudian-library',
      name: 'Freudian Sip at University Library',
      kind: 'Coffee',
      location: CampusBuilding.oviatt,
      openHour: 8,
      closeHour: 20,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['coffee', 'snack', 'study'],
      color: _coffee,
      lat: 34.23991,
      lng: -118.52948,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'freudian-sierra',
      name: 'Freudian Sip at Sierra Center',
      kind: 'Coffee',
      location: CampusBuilding.sierraCenter,
      openHour: 7,
      closeHour: 18,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['coffee', 'snack'],
      color: _coffee,
      lat: 34.23889,
      lng: -118.53133,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'freudian-usu',
      name: 'Freudian Sip at University Student Union',
      kind: 'Coffee',
      location: CampusBuilding.solCenter,
      openHour: 7,
      closeHour: 19,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['coffee', 'snack'],
      color: _coffee,
      lat: 34.23993,
      lng: -118.52716,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'babas-pizza',
      name: "Baba's Pizza",
      kind: 'Pizza',
      location: CampusBuilding.sierraCenter,
      openHour: 10,
      closeHour: 17,
      avgPrice: 9,
      minutesToServe: 15,
      tags: ['hot meals'],
      color: Color(0xFFB91C1C),
      lat: 34.23902,
      lng: -118.53122,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'halal-shack',
      name: 'The Halal Shack',
      kind: 'Bowls',
      location: CampusBuilding.sierraCenter,
      openHour: 10,
      closeHour: 17,
      avgPrice: 11,
      minutesToServe: 16,
      tags: ['protein', 'rice'],
      color: Color(0xFF9A3412),
      lat: 34.23901,
      lng: -118.53111,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'wild-blue',
      name: 'Wild Blue Modern Japanese Kitchen',
      kind: 'Japanese',
      location: CampusBuilding.sierraCenter,
      openHour: 10,
      closeHour: 17,
      avgPrice: 11,
      minutesToServe: 15,
      tags: ['protein', 'light'],
      color: Color(0xFF1E40AF),
      lat: 34.23888,
      lng: -118.53108,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'pueblo',
      name: 'Pueblo',
      kind: 'Mexican',
      location: CampusBuilding.sierraCenter,
      openHour: 10,
      closeHour: 17,
      avgPrice: 10,
      minutesToServe: 15,
      tags: ['protein', 'hot meals'],
      color: Color(0xFFB45309),
      lat: 34.23896,
      lng: -118.53108,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'mercado-sierra',
      name: 'Matador Mercado at Sierra Center',
      kind: 'Market',
      location: CampusBuilding.sierraCenter,
      openHour: 8,
      closeHour: 18,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['snack', 'grab-go'],
      color: _market,
      lat: 34.23893,
      lng: -118.53101,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'mercado-usu',
      name: 'Matador Mercado at University Student Union',
      kind: 'Market',
      location: CampusBuilding.solCenter,
      openHour: 8,
      closeHour: 20,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['snack', 'grab-go'],
      color: _market,
      lat: 34.24004,
      lng: -118.52694,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'mercado-store',
      name: 'Matador Mercado at Campus Store Complex',
      kind: 'Market',
      location: CampusBuilding.bookstoreComplex,
      openHour: 8,
      closeHour: 18,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['snack', 'grab-go'],
      color: _market,
      lat: 34.23731,
      lng: -118.52843,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'mercado-housing',
      name: 'Matador Mercado at Housing',
      kind: 'Market',
      location: CampusBuilding.housingSouth,
      openHour: 9,
      closeHour: 22,
      avgPrice: 6,
      minutesToServe: 8,
      tags: ['snack', 'grab-go'],
      color: _market,
      lat: 34.24786,
      lng: -118.52534,
    ),
    CsunVenue(
      id: 'panda',
      name: 'Panda Express',
      kind: 'Chinese',
      location: CampusBuilding.bookstoreComplex,
      openHour: 10,
      closeHour: 18,
      avgPrice: 11,
      minutesToServe: 14,
      tags: ['protein', 'rice'],
      color: Color(0xFFBE123C),
      lat: 34.23723,
      lng: -118.52858,
      hoursSource: 'OpenStreetMap',
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'el-pollo',
      name: 'El Pollo Loco',
      kind: 'Mexican',
      location: CampusBuilding.bookstoreComplex,
      openHour: 10,
      closeHour: 18,
      avgPrice: 11,
      minutesToServe: 14,
      tags: ['protein', 'grill'],
      color: Color(0xFFA16207),
      lat: 34.23721,
      lng: -118.52853,
      hoursSource: 'OpenStreetMap',
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'karne',
      name: 'Karne',
      kind: 'Grill',
      location: CampusBuilding.bookstoreComplex,
      openHour: 11,
      closeHour: 16,
      avgPrice: 12,
      minutesToServe: 18,
      tags: ['protein', 'grill'],
      color: Color(0xFF7F1D1D),
      lat: 34.23713,
      lng: -118.52856,
      hoursSource: 'OpenStreetMap',
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'sambazon',
      name: 'Sambazon Acai Bowls',
      kind: 'Acai bowls',
      location: CampusBuilding.bookstoreComplex,
      openHour: 9,
      closeHour: 17,
      avgPrice: 10,
      minutesToServe: 10,
      tags: ['snack', 'light'],
      color: Color(0xFF6B21A8),
      lat: 34.23749,
      lng: -118.52839,
    ),
    CsunVenue(
      id: 'subway',
      name: 'Subway',
      kind: 'Sandwiches',
      location: CampusBuilding.usu,
      openHour: 9,
      closeHour: 19,
      avgPrice: 9,
      minutesToServe: 12,
      tags: ['protein', 'light'],
      color: Color(0xFF15803D),
      lat: 34.23968,
      lng: -118.52647,
      indoorSeating: true,
    ),
    CsunVenue(
      id: 'shake-smart',
      name: 'Shake Smart',
      kind: 'Smoothies',
      location: CampusBuilding.studentRecCenter,
      openHour: 8,
      closeHour: 20,
      avgPrice: 9,
      minutesToServe: 10,
      tags: ['protein', 'light', 'snack'],
      color: Color(0xFF0F766E),
      lat: 34.23967,
      lng: -118.52539,
      indoorSeating: true,
    ),
  ];

  static List<CsunVenue> openAt(int hour) =>
      venues.where((v) => v.isOpenAt(hour)).toList();

  static CsunVenue byId(String id) => venues.firstWhere((v) => v.id == id);
}
