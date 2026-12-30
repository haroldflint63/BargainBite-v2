import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the student's settings and classes on this device.
class LocalStore {
  LocalStore(this._prefs);

  final SharedPreferences _prefs;

  /// Change this when the saved format changes, so old data is ignored.
  static const _key = 'bargainbyte.v1';

  Map<String, dynamic> load() {
    try {
      final decoded = jsonDecode(_prefs.getString(_key) ?? '{}');
      return decoded is Map<String, dynamic> ? decoded : {};
    } on FormatException {
      return {};
    }
  }

  Future<void> save(Map<String, dynamic> data) =>
      _prefs.setString(_key, jsonEncode(data));

  Future<void> clear() => _prefs.remove(_key);
}
