// How well the short names on a receipt are written out. Needs Cohere, so CI
// does not run it.
//
//   node scripts/dev_server.mjs &
//   cd bb_app && flutter test evals/receipt_eval_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bb_app/v2/services/photo.dart';
import 'package:bb_app/v2/services/receipt_service.dart';
import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'receipt_lines.dart';
import 'same_origin_client.dart';

/// About as many as a student buys at once.
const _linesOnReceipt = 12;

/// Gives [lines] as if they had been read from a photo. The names come from the
/// real server.
class _ReceiptClient extends SameOriginClient {
  _ReceiptClient(this.lines);

  final List<PrintedLine> lines;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path.endsWith('/ocr')) {
      final text = [for (final (printed, _, _) in lines) '$printed 1.00'];
      return http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode({
            'ParsedResults': [
              {'ParsedText': text.join('\n')}
            ]
          }))),
          200);
    }
    final response = await super.send(request);
    expect(response.statusCode, 200, reason: 'The AI service did not answer.');
    return response;
  }
}

Future<Map<String, Object>> _score(
    List<PrintedLine> lines, List<int> times) async {
  final photo = Photo(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]));
  var (right, kept, wrong, rightCategory) = (0, 0, 0, 0);
  final notRight = <String>[];
  for (final part in lines.slices(_linesOnReceipt)) {
    final service = ReceiptService(
        client: _ReceiptClient(part), proxyUrl: '$evalServer/api/ai');
    final watch = Stopwatch()..start();
    final receipt = (await service.read(photo))!;
    times.add(watch.elapsedMilliseconds);
    service.dispose();

    expect(receipt.lines, hasLength(part.length));
    for (final (i, line) in receipt.lines.indexed) {
      final (printed, name, categories) = part[i];
      final isKept = line.name.toLowerCase() == printed.toLowerCase();
      final isRight = name == null
          ? isKept
          : RegExp(name, caseSensitive: false).hasMatch(line.name);
      if (isRight) {
        right++;
      } else if (isKept) {
        kept++;
      } else {
        wrong++;
      }
      final categoryFits = categories.contains(line.category);
      if (categoryFits) rightCategory++;
      if (!isRight || !categoryFits) {
        notRight.add('$printed: ${line.name}, ${line.category}');
      }
    }
  }
  return {
    'lines': lines.length,
    'right': right,
    'kept_as_printed': kept,
    'wrong': wrong,
    'right_category': rightCategory,
    'not_right': notRight,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test('receipt evals', () async {
    final times = <int>[];
    final result = {
      'data': 'Lines written by the developer, one run',
      'date': DateTime.now().toIso8601String().substring(0, 10),
      'tried': await _score(triedLines, times),
      'new': await _score(newLines, times),
      'lines_on_receipt': _linesOnReceipt,
      'median_ms': times.sorted((a, b) => a - b)[times.length ~/ 2],
    };
    final text = const JsonEncoder.withIndent('  ').convert(result);
    // ignore: avoid_print
    print(text);
    File('evals/results/receipt.json').writeAsStringSync('$text\n');
  }, timeout: Timeout.none);
}
