import 'dart:convert';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _url = 'https://app.test/api/ai';

void main() {
  test('retries server errors and rate limits, then succeeds', () async {
    final statuses = [503, 429, 200];
    final client = AiProxyClient(
      baseUrl: _url,
      client: MockClient(
          (_) async => http.Response('{"ok":true}', statuses.removeAt(0))),
    );
    expect(await client.post('groq', {}), {'ok': true});
    expect(statuses, isEmpty);
  });

  test('waits as long as a busy provider asks, or gives up at once', () async {
    Future<(int calls, Duration waited)> ask(String retryAfter) async {
      var calls = 0;
      final clock = Stopwatch()..start();
      await AiProxyClient(
        baseUrl: _url,
        client: MockClient((_) async => ++calls == 1
            ? http.Response('{}', 429, headers: {'retry-after': retryAfter})
            : http.Response('{"ok":true}', 200)),
      ).post('groq', {});
      return (calls, clock.elapsed);
    }

    final (calls, waited) = await ask('0.6');
    expect(calls, 2);
    expect(waited, greaterThanOrEqualTo(const Duration(milliseconds: 600)));
    expect((await ask('60')).$1, 1);
  });

  test('does not retry a rejected request or invalid JSON', () async {
    for (final response in [
      http.Response('', 400),
      http.Response('<html>', 200),
    ]) {
      var calls = 0;
      final client = AiProxyClient(
        baseUrl: _url,
        client: MockClient((_) async {
          calls++;
          return response;
        }),
      );
      expect(await client.post('groq', {}), isNull);
      expect(calls, 1);
    }
  });

  test('makes no request when there is no proxy', () async {
    final client = AiProxyClient(
      baseUrl: '',
      client: MockClient((_) async => fail('should not be called')),
    );
    expect(await client.post('groq', {}), isNull);
  });

  test('reads Groq and Cohere replies and ignores empty ones', () async {
    AiProxyClient replying(Object body) => AiProxyClient(
          baseUrl: _url,
          client: MockClient((_) async =>
              http.Response.bytes(utf8.encode(jsonEncode(body)), 200)),
        );
    Map<String, Object> groq(String text) => {
          'choices': [
            {
              'message': {'content': text}
            }
          ]
        };

    Future<String?> askGroq(Object body) =>
        replying(body).groqChat([], temperature: 0, maxTokens: 1);

    expect(await askGroq(groq(' Café ☕ ')), 'Café ☕');
    expect(await askGroq(groq('  ')), isNull);
    expect(await askGroq({'choices': <Object>[]}), isNull);
    expect(
      await replying({
        'message': {
          'content': [
            {'text': 'Hi'}
          ]
        }
      }).cohereChat([], temperature: 0, maxTokens: 1),
      'Hi',
    );
  });
}
