import 'package:flutter/material.dart';

/// CSUN-specific reference data: dining venues, common buildings, walking
/// times, and a few rules of thumb for slotting meals around classes.
///
/// All times are local to Northridge (Pacific). Walking times come from the
/// CSUN campus map. Hours/prices are typical published values; treat them as
/// guidance, not contracts.

enum CampusBuilding {
  usu, // University Student Union
  sierraCenter,
  oviatt, // University Library, formerly Oviatt
  jacarandaHall,
  manzanitaHall,
  sequoiaHall,
  redwoodHall,
  bookstoreComplex,
  matadorBookstore,
  housingNorth, // Geronimo's / dorm cluster
  housingSouth,
  studentRecCenter,
  matadome,
  citrusHall,
  liveOakHall,
}

extension CampusBuildingX on CampusBuilding {
  String get label => switch (this) {
        CampusBuilding.usu => 'USU',
        CampusBuilding.sierraCenter => 'Sierra Center',
        CampusBuilding.oviatt => 'University Library',
        CampusBuilding.jacarandaHall => 'Jacaranda Hall',
        CampusBuilding.manzanitaHall => 'Manzanita Hall',
        CampusBuilding.sequoiaHall => 'Sequoia Hall',
        CampusBuilding.redwoodHall => 'Redwood Hall',
        CampusBuilding.bookstoreComplex => 'Bookstore Complex',
        CampusBuilding.matadorBookstore => 'Matador Bookstore',
        CampusBuilding.housingNorth => 'Housing (north)',
        CampusBuilding.housingSouth => 'Housing (south)',
        CampusBuilding.studentRecCenter => 'Student Rec Center',
        CampusBuilding.matadome => 'Matadome',
        CampusBuilding.citrusHall => 'Citrus Hall',
        CampusBuilding.liveOakHall => 'Live Oak Hall',
      };
}

/// [hour] on a 12-hour clock, for example "2 PM".
String formatHour(int hour) {
  final h = hour % 24;
  final twelve = h % 12 == 0 ? 12 : h % 12;
  return '$twelve ${h < 12 ? 'AM' : 'PM'}';
}

/// Typical walking time in minutes between two campus buildings.
/// We keep this small and symmetric — exact paths don't matter for slotting.
int walkMinutes(CampusBuilding a, CampusBuilding b) {
  if (a == b) return 0;
  final pair = <Set<CampusBuilding>, int>{
    {CampusBuilding.usu, CampusBuilding.oviatt}: 5,
    {CampusBuilding.usu, CampusBuilding.sierraCenter}: 8,
    {CampusBuilding.usu, CampusBuilding.jacarandaHall}: 9,
    {CampusBuilding.usu, CampusBuilding.manzanitaHall}: 6,
    {CampusBuilding.usu, CampusBuilding.bookstoreComplex}: 4,
    {CampusBuilding.usu, CampusBuilding.housingNorth}: 12,
    {CampusBuilding.usu, CampusBuilding.housingSouth}: 8,
    {CampusBuilding.oviatt, CampusBuilding.sierraCenter}: 10,
    {CampusBuilding.oviatt, CampusBuilding.jacarandaHall}: 6,
    {CampusBuilding.oviatt, CampusBuilding.manzanitaHall}: 4,
    {CampusBuilding.sierraCenter, CampusBuilding.jacarandaHall}: 11,
    {CampusBuilding.sierraCenter, CampusBuilding.housingNorth}: 7,
    {CampusBuilding.housingNorth, CampusBuilding.housingSouth}: 9,
    {CampusBuilding.studentRecCenter, CampusBuilding.usu}: 6,
    {CampusBuilding.matadome, CampusBuilding.usu}: 11,
  }.map((k, v) => MapEntry(k, v));

  for (final e in pair.entries) {
    if (e.key.contains(a) && e.key.contains(b)) return e.value;
  }
  return 10; // default
}

/// On-campus dining venue.
class CsunVenue {
  const CsunVenue({
    required this.id,
    required this.name,
    required this.kind,
    required this.location,
    required this.openHour,
    required this.closeHour,
    required this.avgPrice,
    required this.acceptsDiningDollars,
    required this.minutesToServe,
    required this.tags,
    required this.color,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String name;
  final String kind; // e.g. 'Burgers', 'Coffee', 'Bowl'
  final CampusBuilding location;
  final int openHour; // 24h, e.g. 7
  final int closeHour; // 24h, e.g. 21
  final double avgPrice;
  final bool acceptsDiningDollars;
  final int minutesToServe; // realistic wait + eat
  final List<String> tags;
  final Color color;
  final double lat;
  final double lng;

  bool isOpenAt(int hour) => hour >= openHour && hour < closeHour;
}

class CsunDining {
  static const venues = <CsunVenue>[
    CsunVenue(
      id: 'gerry',
      name: "Geronimo's",
      kind: 'All-you-care-to-eat',
      location: CampusBuilding.housingNorth,
      openHour: 7,
      closeHour: 21,
      avgPrice: 12.0,
      acceptsDiningDollars: true,
      minutesToServe: 35,
      tags: ['salad bar', 'hot meals', 'unlimited'],
      color: Color(0xFFE85D2C),
      lat: 34.24288,
      lng: -118.52780,
    ),
    CsunVenue(
      id: 'mattys',
      name: "Matty's Burger Bar",
      kind: 'Burgers',
      location: CampusBuilding.usu,
      openHour: 11,
      closeHour: 20,
      avgPrice: 9.5,
      acceptsDiningDollars: true,
      minutesToServe: 18,
      tags: ['protein', 'fast', 'classic'],
      color: Color(0xFFB8261C),
      lat: 34.23932,
      lng: -118.52831,
    ),
    CsunVenue(
      id: 'sushi-ave',
      name: 'Sushi Avenue',
      kind: 'Sushi',
      location: CampusBuilding.usu,
      openHour: 11,
      closeHour: 19,
      avgPrice: 11.0,
      acceptsDiningDollars: true,
      minutesToServe: 12,
      tags: ['light', 'lean', 'grab-go'],
      color: Color(0xFF1B6FFF),
      lat: 34.23944,
      lng: -118.52834,
    ),
    CsunVenue(
      id: 'panda',
      name: 'Panda Express',
      kind: 'Chinese',
      location: CampusBuilding.usu,
      openHour: 10,
      closeHour: 21,
      avgPrice: 10.5,
      acceptsDiningDollars: true,
      minutesToServe: 14,
      tags: ['hot', 'protein', 'rice'],
      color: Color(0xFFD2232A),
      lat: 34.23927,
      lng: -118.52838,
    ),
    CsunVenue(
      id: 'subway',
      name: 'Subway',
      kind: 'Sandwich',
      location: CampusBuilding.usu,
      openHour: 9,
      closeHour: 19,
      avgPrice: 8.5,
      acceptsDiningDollars: true,
      minutesToServe: 10,
      tags: ['custom', 'fast', 'lean'],
      color: Color(0xFF008C15),
      lat: 34.23921,
      lng: -118.52844,
    ),
    CsunVenue(
      id: 'freudian',
      name: 'Freudian Sip',
      kind: 'Coffee + Bites',
      location: CampusBuilding.oviatt,
      openHour: 7,
      closeHour: 22,
      avgPrice: 6.0,
      acceptsDiningDollars: true,
      minutesToServe: 8,
      tags: ['coffee', 'snack', 'study'],
      color: Color(0xFF6B3F22),
      lat: 34.24028,
      lng: -118.52866,
    ),
    CsunVenue(
      id: 'el-pollo',
      name: 'El Pollo Loco',
      kind: 'Mexican',
      location: CampusBuilding.usu,
      openHour: 10,
      closeHour: 20,
      avgPrice: 11.0,
      acceptsDiningDollars: true,
      minutesToServe: 14,
      tags: ['protein', 'flame-grilled'],
      color: Color(0xFFE9A41B),
      lat: 34.23938,
      lng: -118.52861,
    ),
    CsunVenue(
      id: 'pub-sports',
      name: 'Pub Sports Grill',
      kind: 'American',
      location: CampusBuilding.usu,
      openHour: 11,
      closeHour: 22,
      avgPrice: 13.0,
      acceptsDiningDollars: true,
      minutesToServe: 25,
      tags: ['social', 'sit-down'],
      color: Color(0xFF2A2A2A),
      lat: 34.23916,
      lng: -118.52822,
    ),
    CsunVenue(
      id: 'sierra-square',
      name: 'Sierra Square',
      kind: 'Marketplace',
      location: CampusBuilding.sierraCenter,
      openHour: 8,
      closeHour: 16,
      avgPrice: 9.0,
      acceptsDiningDollars: true,
      minutesToServe: 15,
      tags: ['variety', 'fresh', 'study'],
      color: Color(0xFFB54900),
      lat: 34.23843,
      lng: -118.52688,
    ),
  ];

  static List<CsunVenue> openAt(int hour) =>
      venues.where((v) => v.isOpenAt(hour)).toList();

  static CsunVenue byId(String id) => venues.firstWhere((v) => v.id == id);
}
