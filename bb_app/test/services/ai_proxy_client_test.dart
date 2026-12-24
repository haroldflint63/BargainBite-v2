import 'dart:convert';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/services/ocr_service.dart';
import 'package:bb_app/services/receipt_insight_service.dart';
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

  test('receipt insights use the AI reply, or rules when it is unusable',
      () async {
    final receipt = ReceiptScanResult(
      rawText: 'x',
      items: [ReceiptItem(name: 'Latte', price: 4)],
      subtotal: 4,
      total: 4,
    );
    Future<ReceiptInsights> analyse(String text) => ReceiptInsightService(
          proxyUrl: _url,
          httpClient: MockClient((_) async => http.Response(
              jsonEncode({
                'message': {
                  'content': [
                    {'text': text}
                  ]
                }
              }),
              200)),
        ).analyse(receipt);

    final ai = await analyse(
        '{"items":[{"index":1,"category":"Drinks"}],"summary":"One latte."}');
    expect(ai.usedFallback, isFalse);
    expect(ai.summary, 'One latte.');
    expect(ai.topCategory, 'Drinks');
    expect((await analyse('not json')).usedFallback, isTrue);
  });
}
