import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../services/ai_proxy_client.dart';
import 'schedule_import_service.dart';

/// Finds out what food a photo or a barcode shows. It saves nothing: the
/// student checks the result first.
class PantryService {
  PantryService({AiProxyClient? ai, http.Client? client})
      : _ai = ai ?? AiProxyClient(),
        _client = client ?? http.Client();

  final AiProxyClient _ai;
  final http.Client _client;

  static const _timeout = Duration(seconds: 8);
  static const _maxItems = 30;

  /// Names of the food in a photo of groceries or of a receipt. Null when it
  /// could not be read.
  Future<List<String>?> readPhoto(Uint8List image) async {
    final reply = await _ai
        .post('pantry', {'image': ScheduleImportService.dataUrl(image)});
    if (reply
        case {
          'choices': [{'message': {'content': final String content}}, ...],
        }) {
      try {
        return parse(jsonDecode(content));
      } on FormatException {
        return null;
      }
    }
    return null;
  }

  /// Keeps only short names. The model's output is not trusted.
  static List<String> parse(Object? json) {
    final items = json is Map ? json['items'] : null;
    if (items is! List) return const [];
    return {
      for (final item in items.whereType<String>())
        if (RegExp(r"^[\p{L}\p{N} '&%.,-]{2,40}$", unicode: true)
            .hasMatch(item.trim()))
          item.trim().toLowerCase(),
    }.take(_maxItems).toList();
  }

  /// Whether [code] is a whole barcode. The last digit checks the others, so
  /// this catches typing mistakes.
  static bool isBarcode(String code) {
    if (!RegExp(r'^(\d{8}|\d{12,14})$').hasMatch(code)) return false;
    var sum = 0;
    for (var i = 0; i < code.length; i++) {
      final fromRight = code.length - 1 - i;
      sum += int.parse(code[i]) * (fromRight.isOdd ? 3 : 1);
    }
    return sum % 10 == 0;
  }

  /// The product's name on Open Food Facts, or null when it is not listed.
  /// Throws when the service does not answer.
  Future<String?> lookUp(String barcode) async {
    final response = await _client
        .get(Uri.https('world.openfoodfacts.org', '/api/v2/product/$barcode',
            {'fields': 'product_name,brands'}))
        .timeout(_timeout);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw http.ClientException('status ${response.statusCode}');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body case {'product': {'product_name': final String name}}
        when name.trim().isNotEmpty) {
      final brand = '${body['product']['brands'] ?? ''}'.split(',').first;
      final full = name.toLowerCase().contains(brand.toLowerCase())
          ? name
          : '$brand $name';
      return full.trim();
    }
    return null;
  }

  void dispose() {
    _ai.dispose();
    _client.close();
  }
}
