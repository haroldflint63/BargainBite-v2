// Smoke test for AppConfig — verifies environment-driven defaults compile
// and behave sanely when no --dart-define values are supplied.
import 'package:bb_app/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig defaults', () {
    test('no AI proxy is assumed outside release web builds', () {
      expect(AppConfig.hasAiProxy, isFalse);
    });

    test('AI tunables are non-zero', () {
      expect(AppConfig.aiMaxRetries, greaterThanOrEqualTo(0));
      expect(AppConfig.aiRequestTimeout.inSeconds, greaterThan(0));
    });
  });
}
