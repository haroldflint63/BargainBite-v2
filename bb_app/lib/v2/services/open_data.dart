import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// A public JSON response, and when it was fetched.
typedef Fetched = ({Object json, DateTime at, bool fromCache});

/// Reads public web APIs, and keeps the last good answer for when they fail.
///
/// Each request has a time limit and one retry. After a failure the source is
/// left alone for a minute, so a broken service is not asked over and over.
class OpenData {
  OpenData({http.Client? client, SharedPreferences? prefs, this.clock})
      : _client = client ?? http.Client(),
        _prefs = prefs;

  final http.Client _client;
  final SharedPreferences? _prefs;
  final DateTime Function()? clock;

  static const _timeout = Duration(seconds: 8);
  static const _pauseAfterFailure = Duration(minutes: 1);
  static const _prefix = 'bargainbyte.source.';

  final _failedAt = <String, DateTime>{};

  DateTime _now() => (clock ?? DateTime.now)();

  /// Returns the answer for [uri], or the saved one if it is at most [keepFor]
  /// old, or null. A saved answer younger than [freshFor] is used directly.
  Future<Fetched?> get(
    String name,
    Uri uri, {
    Duration freshFor = const Duration(minutes: 10),
    Duration keepFor = const Duration(hours: 12),
  }) async {
    final saved = _load(name);
    final age = saved == null ? null : _now().difference(saved.at);
    if (saved != null && age! < freshFor) {
      return (json: saved.json, at: saved.at, fromCache: false);
    }
    final failed = _failedAt[name];
    if (failed == null || _now().difference(failed) >= _pauseAfterFailure) {
      final json = await _fetch(name, uri);
      if (json != null) {
        _failedAt.remove(name);
        final at = _now();
        _save(name, json, at);
        return (json: json, at: at, fromCache: false);
      }
      _failedAt[name] = _now();
    }
    return saved != null && age! < keepFor
        ? (json: saved.json, at: saved.at, fromCache: true)
        : null;
  }

  Future<Object?> _fetch(String name, Uri uri) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 1));
      try {
        final response = await _client.get(uri).timeout(_timeout);
        if (response.statusCode == 200) {
          return jsonDecode(utf8.decode(response.bodyBytes)) as Object?;
        }
        debugPrint('[OpenData] $name: HTTP ${response.statusCode}');
        if (response.statusCode != 429 && response.statusCode < 500) {
          return null;
        }
      } catch (e) {
        debugPrint('[OpenData] $name: $e');
      }
    }
    return null;
  }

  Fetched? _load(String name) {
    final text = _prefs?.getString('$_prefix$name');
    if (text == null) return null;
    try {
      if (jsonDecode(text)
          case {'at': final String at, 'json': final Object json}) {
        return (json: json, at: DateTime.parse(at), fromCache: true);
      }
    } on FormatException {
      // An old or damaged entry is the same as none.
    }
    return null;
  }

  void _save(String name, Object json, DateTime at) => _prefs?.setString(
      '$_prefix$name', jsonEncode({'at': at.toIso8601String(), 'json': json}));

  void dispose() => _client.close();
}
