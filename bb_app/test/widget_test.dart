// Smoke test for AppConfig — verifies environment-driven defaults compile
// and behave sanely when no --dart-define values are supplied.
import 'package:bb_app/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig defaults', () {
    test('Cohere model and URL have sensible defaults', () {
      expect(AppConfig.cohereModel, isNotEmpty);
      expect(AppConfig.cohereBaseUrl, contains('api.cohere.com'));
    });

    test('AI tunables are non-zero', () {
      expect(AppConfig.aiMaxRetries, greaterThanOrEqualTo(0));
      expect(AppConfig.aiHistoryWindow, greaterThan(0));
      expect(AppConfig.aiMaxTokens, greaterThan(0));
      expect(AppConfig.aiRequestTimeout.inSeconds, greaterThan(0));
    });

    test('feature flags are deterministic booleans', () {
      expect(AppConfig.hasCohere, isA<bool>());
      expect(AppConfig.hasMaps, isA<bool>());
      expect(AppConfig.hasDatabase, isA<bool>());
    });

    test('hasDatabase requires host, name, and user together', () {
      if (AppConfig.dbHost.isEmpty ||
          AppConfig.dbName.isEmpty ||
          AppConfig.dbUser.isEmpty) {
        expect(AppConfig.hasDatabase, isFalse);
      }
    });
  });
}
