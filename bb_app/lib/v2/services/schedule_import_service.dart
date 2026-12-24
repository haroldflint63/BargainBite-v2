import 'dart:convert';
import 'dart:typed_data';

import '../../services/ai_proxy_client.dart';
import '../data/csun_data.dart';
import '../data/models.dart';

/// A class read from a photo. One that meets twice a week appears twice.
class ImportedClass {
  const ImportedClass(this.block, {required this.buildingKnown});

  final ClassBlock block;

  /// False when the photo's building is missing or not on our map, so the
  /// planner uses the library, in the middle of campus.
  final bool buildingKnown;
}

/// Reads classes from a photo or screenshot of a schedule.
class ScheduleImportService {
  ScheduleImportService({AiProxyClient? client})
      : _ai = client ?? AiProxyClient();

  final AiProxyClient _ai;

  static const maxBytes = 3 * 1024 * 1024;
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Building codes CSUN prints in front of room numbers.
  static const _codes = {
    'JD': CampusBuilding.jacarandaHall,
    'SQ': CampusBuilding.sequoiaHall,
    'MZ': CampusBuilding.manzanitaHall,
    'LO': CampusBuilding.liveOakHall,
    'RE': CampusBuilding.redwoodHall,
  };

  /// Returns null when the photo could not be read, and an empty list when it
  /// shows no classes.
  Future<List<ImportedClass>?> read(Uint8List image) async {
    final reply = await _ai.post('schedule', {
      'image': 'data:${_mimeType(image)};base64,${base64Encode(image)}',
    });
    if (reply
        case {
          'choices': [{'message': {'content': final String content}}, ...],
        }) {
      try {
        return parse(jsonDecode(content));
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  /// Keeps only entries that make sense. The model's output is not trusted.
  static List<ImportedClass> parse(Object? json) {
    final classes = json is Map ? json['classes'] : null;
    if (classes is! List) return const [];
    final found = <ImportedClass>[];
    for (final (i, item) in classes.take(20).indexed) {
      if (item
          case {
            'label': final String label,
            'days': final List<dynamic> days,
            'start': final String startText,
            'end': final String endText,
          }) {
        final start = _hour(startText, roundUp: false);
        final end = _hour(endText, roundUp: true);
        final name = label.trim();
        if (start == null || end == null || end <= start || name.isEmpty) {
          continue;
        }
        final building = _building(item['building']);
        for (final day in {for (final d in days) _days.indexOf('$d')}) {
          if (day < 0) continue;
          found.add(ImportedClass(
            ClassBlock(
              id: 'photo-${DateTime.now().microsecondsSinceEpoch}-$i-$day',
              label: name.length > 40 ? name.substring(0, 40) : name,
              day: day,
              startHour: start,
              endHour: end,
              location: building ?? CampusBuilding.oviatt,
            ),
            buildingKnown: building != null,
          ));
        }
      }
    }
    return found
      ..sort((a, b) => (a.block.day * 24 + a.block.startHour)
          .compareTo(b.block.day * 24 + b.block.startHour));
  }

  /// The planner works in whole hours, so a class covers every hour it touches.
  static int? _hour(String time, {required bool roundUp}) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(time.trim());
    if (match == null) return null;
    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    if (hour > 23 || minute > 59) return null;
    return roundUp && minute > 0 ? hour + 1 : hour;
  }

  static CampusBuilding? _building(Object? value) {
    if (value is! String) return null;
    final text = value.toLowerCase();
    for (final building in CampusBuilding.values) {
      if (text.contains(building.label.toLowerCase())) return building;
    }
    final code = RegExp(r'^([A-Z]{2})\s?\d').firstMatch(value.trim())?[1];
    return _codes[code];
  }

  static String _mimeType(Uint8List bytes) => switch (bytes) {
        [0x89, 0x50, ...] => 'image/png',
        [0x52, 0x49, 0x46, 0x46, ...] => 'image/webp',
        _ => 'image/jpeg',
      };

  void dispose() => _ai.dispose();
}
