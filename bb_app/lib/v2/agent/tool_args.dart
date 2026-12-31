import 'package:latlong2/latlong.dart';

import '../data/csun_data.dart';
import '../planner/week_planner.dart';

/// Reads and checks the arguments a model gave a tool.
///
/// A [FormatException] message goes back to the model, so each one says what
/// would be right.
extension type ToolArgs(Map<String, dynamic> _args) {
  Object? operator [](String field) => _args[field];

  double? number(String field) {
    final value = _args[field];
    if (value == null) return null;
    final parsed =
        value is num ? value.toDouble() : double.tryParse(value.toString());
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      throw FormatException('$field must be a positive number');
    }
    return parsed;
  }

  int? whole(String field, {required int min, required int max}) {
    final value = number(field);
    if (value == null) return null;
    if (value < min || value > max || value != value.roundToDouble()) {
      throw FormatException('$field must be a whole number from $min to $max');
    }
    return value.toInt();
  }

  int? hour(String field) => whole(field, min: 0, max: 24);

  /// 0 is Monday. Only names are accepted: models disagree about whether
  /// Tuesday is 1 or 2.
  int? get day {
    final name = textOrNull('day')?.toLowerCase();
    if (name == null) return null;
    final day = WeekPlan.dayNames
        .indexWhere((short) => name.startsWith(short.toLowerCase()));
    return day >= 0
        ? day
        : throw const FormatException('day must be a name, such as Tuesday');
  }

  String text(String field, {int max = 60}) {
    final value = _args[field];
    if (value is! String || value.trim().isEmpty || value.length > max) {
      throw FormatException('$field must be text of up to $max characters');
    }
    return value.trim();
  }

  String? textOrNull(String field, {int max = 200}) =>
      '${_args[field] ?? ''}'.trim().isEmpty ? null : text(field, max: max);

  CampusBuilding building(String field) => findBuilding(text(field));

  /// A building or a dining venue.
  ({String label, LatLng at}) place(String field) {
    final name = text(field).toLowerCase();
    final venue = CsunDining.venues
        .where((v) => v.name.toLowerCase().contains(name))
        .firstOrNull;
    if (venue != null) {
      return (label: venue.name, at: LatLng(venue.lat, venue.lng));
    }
    final building = findBuilding(name);
    return (label: building.label, at: LatLng(building.lat, building.lng));
  }
}

const _otherNames = {
  'library': CampusBuilding.oviatt,
  'oviatt library': CampusBuilding.oviatt,
  'student union': CampusBuilding.usu,
  'bookstore': CampusBuilding.bookstoreComplex,
  'campus store': CampusBuilding.bookstoreComplex,
  'dorm': CampusBuilding.housingNorth,
  'dorms': CampusBuilding.housingNorth,
  'student housing': CampusBuilding.housingNorth,
  'gym': CampusBuilding.studentRecCenter,
  'src': CampusBuilding.studentRecCenter,
  'recreation center': CampusBuilding.studentRecCenter,
};

/// Finds the building that [name] means, such as "library" or "Jacaranda".
CampusBuilding findBuilding(String name) {
  final text =
      name.toLowerCase().replaceAll(RegExp(r'^the |[^a-z() ]'), '').trim();
  final exact = _otherNames[text] ??
      CampusBuilding.values
          .where((b) =>
              b.name.toLowerCase() == text || b.label.toLowerCase() == text)
          .firstOrNull;
  if (exact != null) return exact;
  final close = [
    if (text.length >= 3)
      for (final b in CampusBuilding.values)
        if (b.label.toLowerCase().contains(text) ||
            text.startsWith(b.label.toLowerCase()))
          b,
  ];
  if (close.length == 1) return close.single;
  throw FormatException(close.isEmpty
      ? '"$name" is not a campus building the app knows. Ask the student which '
          'building they mean'
      : 'Ask the student which one: ${close.map((b) => b.label).join(', ')}');
}
