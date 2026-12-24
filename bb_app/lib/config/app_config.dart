/// Central, type-safe runtime configuration.
///
/// Values are injected at build time via `--dart-define` and end up readable in
/// the compiled app, so only public values belong here. AI provider keys stay on
/// the server: see `api/ai/[provider].mjs`.
///
/// Example:
///   flutter run --dart-define=AI_PROXY_URL=https://example.com/api/ai
library;

import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  // -------- AI proxy --------
  static const String _aiProxyOverride = String.fromEnvironment('AI_PROXY_URL');

  /// Base URL of the server-side AI proxy, or empty when there is none.
  /// Release web builds use the proxy deployed next to them.
  static String get aiProxyUrl {
    if (_aiProxyOverride.isNotEmpty) return _aiProxyOverride;
    return kIsWeb && kReleaseMode ? '${Uri.base.origin}/api/ai' : '';
  }

  // -------- Maps --------
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  // -------- Database --------
  static const String dbHost =
      String.fromEnvironment('DB_HOST', defaultValue: '');
  static const int dbPort = int.fromEnvironment('DB_PORT', defaultValue: 5432);
  static const String dbName =
      String.fromEnvironment('DB_NAME', defaultValue: '');
  static const String dbUser =
      String.fromEnvironment('DB_USER', defaultValue: '');
  static const String dbPassword =
      String.fromEnvironment('DB_PASSWORD', defaultValue: '');

  // Supabase — managed Postgres + auth + realtime (https://supabase.com).
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasDatabase =>
      dbHost.isNotEmpty && dbName.isNotEmpty && dbUser.isNotEmpty;
  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  static bool get hasAiProxy => aiProxyUrl.isNotEmpty;
  static bool get hasMaps => googleMapsApiKey.isNotEmpty;

  // -------- Tunables --------
  static const Duration aiRequestTimeout = Duration(seconds: 15);
  static const int aiMaxRetries = 2;
  static const int aiHistoryWindow = 10;
  static const int aiMaxTokens = 500;
}
