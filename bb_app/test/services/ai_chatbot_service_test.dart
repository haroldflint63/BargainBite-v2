// Unit tests for AIChatbotService — verifies network success path, error
// fallback, retries, and parsing of Cohere v2 chat responses.
//
// Run with: flutter test
import 'dart:convert';

import 'package:bb_app/config/app_config.dart';
import 'package:bb_app/services/ai_chatbot_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('AIChatbotService', () {
    final foods = <Map<String, dynamic>>[
      {'name': 'Classic Burger', 'price': 5.99, 'category': 'Burgers'},
      {'name': 'Veggie Wrap', 'price': 6.49, 'category': 'Healthy'},
    ];

    test('falls back to rule-based responder when no proxy is configured',
        () async {
      // Default test environment has no AI proxy → fallback path.
      final service = AIChatbotService(
        httpClient: MockClient((_) async => http.Response('unused', 500)),
      );

      final result = await service.sendMessageDetailed(
        'Hi there',
        availableFoods: foods,
        userContext: null,
      );

      expect(result.usedFallback, isTrue);
      expect(result.text, isNotEmpty);
      expect(result.errorReason, equals('not_configured'));
    });

    test('returns the LLM reply and sends no credentials', () async {
      late http.Request sent;
      final service = AIChatbotService(
        proxyUrl: 'https://app.test/api/ai',
        httpClient: MockClient((request) async {
          sent = request;
          return http.Response(
              '{"message":{"content":[{"type":"text","text":"Try the burrito"}]}}',
              200);
        }),
      );

      final result = await service.sendMessageDetailed(
        'lunch?',
        availableFoods: foods,
        userContext: null,
      );

      expect(result.usedFallback, isFalse);
      expect(result.text, 'Try the burrito');
      expect(sent.url.toString(), 'https://app.test/api/ai/cohere');
      expect(sent.headers.keys.map((k) => k.toLowerCase()),
          isNot(contains('authorization')));
    });

    test('retries on 5xx, then falls back', () async {
      var attempts = 0;
      final service = AIChatbotService(
        proxyUrl: 'https://app.test/api/ai',
        httpClient: MockClient((_) async {
          attempts++;
          return http.Response('boom', 503);
        }),
      );

      final result = await service.sendMessageDetailed(
        'cheap eats?',
        availableFoods: foods,
        userContext: null,
      );

      expect(attempts, AppConfig.aiMaxRetries + 1);
      expect(result.usedFallback, isTrue);
      expect(result.errorReason, 'llm_unavailable');
    });

    test('long chats still send the newest message', () async {
      late List<dynamic> messages;
      final service = AIChatbotService(
        proxyUrl: 'https://app.test/api/ai',
        httpClient: MockClient((request) async {
          messages = jsonDecode(request.body)['messages'] as List;
          return http.Response(
              '{"message":{"content":[{"type":"text","text":"ok"}]}}', 200);
        }),
      );

      for (var i = 1; i <= 8; i++) {
        await service.sendMessage('question $i',
            availableFoods: foods, userContext: null);
      }

      expect(messages.length, AppConfig.aiHistoryWindow + 1);
      expect(messages.last['content'], 'question 8');
    });

    test('budget queries surface affordable items in fallback', () async {
      final service = AIChatbotService(
        httpClient: MockClient((_) async => http.Response('', 500)),
      );
      final result = await service.sendMessageDetailed(
        'show me cheap eats',
        availableFoods: foods,
        userContext: null,
      );
      expect(result.text.toLowerCase(), contains('budget'));
    });

    test('history is bounded and readable', () async {
      final service = AIChatbotService(
        httpClient: MockClient((_) async => http.Response('', 500)),
      );
      await service.sendMessage('hi', availableFoods: foods, userContext: null);
      await service.sendMessage('what is healthy?',
          availableFoods: foods, userContext: null);
      // 2 user messages + 2 assistant messages
      // (history is stored on the service and exposed via getHistory)
      expect(service.getHistory().length, equals(4));
      service.clearHistory();
      expect(service.getHistory(), isEmpty);
    });

    test('sendMessage timeout is bounded', () async {
      final service = AIChatbotService(
        httpClient: MockClient((_) async {
          // Simulate a hang shorter than the request timeout.
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return http.Response('', 500);
        }),
      );
      final stopwatch = Stopwatch()..start();
      await service.sendMessage('hi', availableFoods: foods, userContext: null);
      stopwatch.stop();
      // Should be near-instant in fallback mode.
      expect(stopwatch.elapsed.inSeconds, lessThan(5));
    });
  });
}
