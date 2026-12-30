/// Central, type-safe runtime configuration.
///
/// Values are injected at build time via `--dart-define` and end up readable in
/// the compiled app, so only public values belong here. AI provider keys stay on
/// the server: see `api/ai/[provider].mjs`.
///
/// Example:
///   flutter run --dart-define=AI_PROXY_URL=http://localhost:8080/api/ai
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

  /// Base URL of the campus data API (`api/campus`), or empty when there is
  /// none. It is deployed next to the AI proxy.
  static String get campusApiUrl => aiProxyUrl.isEmpty
      ? ''
      : aiProxyUrl.replaceFirst(RegExp(r'/ai/?$'), '/campus');

  // Supabase — managed Postgres + auth + realtime (https://supabase.com).
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  static bool get hasAiProxy => aiProxyUrl.isNotEmpty;

  // -------- Tunables --------
  static const Duration aiRequestTimeout = Duration(seconds: 15);
  static const int aiMaxRetries = 2;
}
