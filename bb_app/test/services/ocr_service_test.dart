import 'dart:convert';
import 'dart:typed_data';

import 'package:bb_app/services/ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('OcrService.scanReceipt', () {
    final fakeBytes = Uint8List.fromList(List<int>.filled(64, 0));

    test('parses items, total, and uses demo-key fallback marker', () async {
      final ocrPayload = '''
WHOPPER MEAL ............ 8.99
2x FRIES .... 4.50
COKE \$1.99
SUBTOTAL ......... 15.48
TAX .............. 1.39
TOTAL ............ 16.87
''';

      final mock = MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode({
            'IsErroredOnProcessing': false,
            'ParsedResults': [
              {'ParsedText': ocrPayload}
            ],
          }))),
          200,
        );
      });

      final svc = OcrService(httpClient: mock);
      final result = await svc.scanReceipt(fakeBytes);

      expect(result.items.length, 3);
      expect(result.items.first.name, 'WHOPPER MEAL');
      expect(result.items.first.price, closeTo(8.99, 0.001));
      final fries = result.items[1];
      expect(fries.quantity, 2);
      expect(fries.lineTotal, closeTo(9.0, 0.001));
      expect(result.total, closeTo(16.87, 0.001));
      expect(result.usedFallback, true); // no OCR_SPACE_API_KEY set in tests
      expect(result.errorReason, 'demo_key');
    });

    test('returns empty graceful result when network fails', () async {
      final mock = MockClient.streaming((request, _) async {
        throw http.ClientException('boom');
      });

      final svc = OcrService(httpClient: mock);
      final result = await svc.scanReceipt(fakeBytes);

      expect(result.items, isEmpty);
      expect(result.total, 0);
      expect(result.usedFallback, true);
      expect(result.errorReason, 'ocr_unavailable');
    });

    test('skips skip-listed lines like SUBTOTAL / TAX / VISA', () async {
      final mock = MockClient.streaming((request, _) async {
        return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode({
            'IsErroredOnProcessing': false,
            'ParsedResults': [
              {
                'ParsedText':
                    'TIP ........ 2.00\nVISA ............ 18.87\nThank you!\n'
              }
            ],
          }))),
          200,
        );
      });
      final svc = OcrService(httpClient: mock);
      final result = await svc.scanReceipt(fakeBytes);
      expect(result.items, isEmpty);
    });

    test('returns null-safe result on auth failure', () async {
      final mock = MockClient.streaming((request, _) async {
        return http.StreamedResponse(const Stream.empty(), 401);
      });
      final svc = OcrService(httpClient: mock);
      final result = await svc.scanReceipt(fakeBytes);
      expect(result.items, isEmpty);
      expect(result.errorReason, 'ocr_unavailable');
    });
  });

  test('asks for table layout and reads its tab-separated rows', () async {
    late String sent;
    final service = OcrService(
      httpClient: MockClient((request) async {
        sent = String.fromCharCodes(request.bodyBytes);
        return http.Response(
            jsonEncode({
              'ParsedResults': [
                {
                  'ParsedText': 'Bean Burrito\t4.25\t\r\nDrip Coffee\t2.25\t'
                      '\r\nTAX\t0.62\t\r\nTOTAL\t7.12\t'
                }
              ],
            }),
            200);
      }),
    );
    final result = await service.scanReceipt(Uint8List(4));
    expect(sent, contains('name="isTable"'));
    expect([for (final item in result.items) (item.name, item.price)],
        [('Bean Burrito', 4.25), ('Drip Coffee', 2.25)]);
    expect(result.total, 7.12);
  });

  test('ReceiptItem.copyWith preserves untouched fields', () {
    final base = ReceiptItem(name: 'Coke', price: 1.99, quantity: 2);
    final c = base.copyWith(category: 'Drinks');
    expect(c.name, 'Coke');
    expect(c.quantity, 2);
    expect(c.category, 'Drinks');
    expect(c.lineTotal, closeTo(3.98, 0.001));
  });
}
