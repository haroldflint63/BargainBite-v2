import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// A single line item extracted from a receipt.
class ReceiptItem {
  ReceiptItem({
    required this.name,
    required this.price,
    this.quantity = 1,
    this.category,
    this.isFood = true,
  });

  final String name;
  final double price;
  final int quantity;
  final String? category; // populated by [ReceiptInsightService]
  final bool isFood;

  ReceiptItem copyWith({String? category, bool? isFood}) => ReceiptItem(
        name: name,
        price: price,
        quantity: quantity,
        category: category ?? this.category,
        isFood: isFood ?? this.isFood,
      );

  double get lineTotal => price * quantity;

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'quantity': quantity,
        'category': category,
        'isFood': isFood,
      };
}

/// Result of running OCR + parsing on a receipt image.
class ReceiptScanResult {
  ReceiptScanResult({
    required this.rawText,
    required this.items,
    required this.subtotal,
    required this.total,
    this.usedFallback = false,
    this.errorReason,
  });

  final String rawText;
  final List<ReceiptItem> items;
  final double subtotal;
  final double total;
  final bool usedFallback;
  final String? errorReason;

  ReceiptScanResult copyWithItems(List<ReceiptItem> newItems) =>
      ReceiptScanResult(
        rawText: rawText,
        items: newItems,
        subtotal: subtotal,
        total: total,
        usedFallback: usedFallback,
        errorReason: errorReason,
      );

  bool get isEmpty => items.isEmpty && rawText.isEmpty;
}

/// Receipt OCR backed by [OCR.space](https://ocr.space/ocrapi) — a free,
/// no-credit-card REST API with a generous 25 000 requests/month tier.
///
/// The service is fully async, retried with exponential backoff on transient
/// failures, bounded by [AppConfig.aiRequestTimeout], and degrades gracefully:
/// if the network call fails, the regex line-item parser still runs against
/// any text it received, and an empty-but-valid [ReceiptScanResult] is
/// returned so the UI never sees a thrown exception.
class OcrService {
  OcrService({http.Client? httpClient, String? proxyUrl})
      : _http = httpClient ?? http.Client(),
        _proxyUrl = proxyUrl ?? AppConfig.aiProxyUrl;

  static const String _logName = 'bb_app.OcrService';
  static const String _demoEndpoint = 'https://api.ocr.space/parse/image';

  /// Public demo key documented by OCR.space, used only when there is no proxy.
  static const String _publicDemoKey = 'helloworld';

  final http.Client _http;
  final String _proxyUrl;

  /// Whether scans go through the server-side proxy, which holds the real key.
  bool get hasProductionKey => _proxyUrl.isNotEmpty;

  /// Scan a receipt image. Always returns a non-null result.
  Future<ReceiptScanResult> scanReceipt(
    Uint8List imageBytes, {
    String filename = 'receipt.jpg',
  }) async {
    final ocrText = await _runOcr(imageBytes, filename);
    if (ocrText == null) {
      return ReceiptScanResult(
        rawText: '',
        items: const [],
        subtotal: 0,
        total: 0,
        usedFallback: true,
        errorReason: 'ocr_unavailable',
      );
    }
    final items = _parseLineItems(ocrText);
    final subtotal = items.fold<double>(0, (sum, it) => sum + it.lineTotal);
    final total = _extractTotal(ocrText) ?? subtotal;
    return ReceiptScanResult(
      rawText: ocrText,
      items: items,
      subtotal: subtotal,
      total: total,
      usedFallback: !hasProductionKey,
      errorReason: hasProductionKey ? null : 'demo_key',
    );
  }

  Future<String?> _runOcr(Uint8List imageBytes, String filename) async {
    final uri = Uri.parse(hasProductionKey ? '$_proxyUrl/ocr' : _demoEndpoint);
    Object? lastError;
    for (var attempt = 0; attempt <= AppConfig.aiMaxRetries; attempt++) {
      try {
        final request = http.MultipartRequest('POST', uri)
          ..fields['language'] = 'eng'
          ..fields['isOverlayRequired'] = 'false'
          ..fields['detectOrientation'] = 'true'
          ..fields['scale'] = 'true'
          // Keeps each item on the same line as its price.
          ..fields['isTable'] = 'true'
          ..fields['OCREngine'] = '2'
          ..files.add(http.MultipartFile.fromBytes(
            'file',
            imageBytes,
            filename: filename,
          ));

        if (!hasProductionKey) request.headers['apikey'] = _publicDemoKey;

        final streamed =
            await _http.send(request).timeout(AppConfig.aiRequestTimeout);
        final response = await http.Response.fromStream(streamed);

        if (response.statusCode == 401 || response.statusCode == 403) {
          developer.log(
            'OCR request refused (${response.statusCode}).',
            name: _logName,
          );
          return null;
        }

        if (response.statusCode == 200) {
          final parsed = _extractParsedText(response.body);
          if (parsed != null) return parsed;
          // Treat empty parse as a soft failure — no point retrying.
          return '';
        }

        lastError = 'HTTP ${response.statusCode}';
      } on TimeoutException catch (e) {
        lastError = e;
      } on http.ClientException catch (e) {
        lastError = e;
      }

      if (attempt < AppConfig.aiMaxRetries) {
        final delayMs = 500 * (1 << attempt);
        await Future<void>.delayed(Duration(milliseconds: delayMs));
      }
    }
    developer.log(
      'OCR.space request failed after ${AppConfig.aiMaxRetries + 1} attempts: '
      '$lastError',
      name: _logName,
    );
    return null;
  }

  static String? _extractParsedText(String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      if (decoded['IsErroredOnProcessing'] == true) return null;
      final results = decoded['ParsedResults'];
      if (results is List && results.isNotEmpty) {
        final first = results.first as Map<String, dynamic>;
        return (first['ParsedText'] as String?)?.trim();
      }
    } catch (_) {
      // fall through to null
    }
    return null;
  }

  /// Tolerant regex parser for receipt line items.
  /// Recognises rows like:
  ///   `Whopper ........ 6.99`
  ///   `2x Fries .... 4.50`
  ///   `Coke \$1.99`
  static List<ReceiptItem> _parseLineItems(String text) {
    final items = <ReceiptItem>[];
    final lines = text.split(RegExp(r'[\r\n]+'));
    final lineRe = RegExp(
      r'^\s*(?:(\d+)\s*[xX@]\s+)?(.+?)[\s.\$:]+(\d{1,4}\.\d{2})\s*$',
    );
    final skip = RegExp(
      r'^(subtotal|total|tax|tip|change|cash|visa|debit|credit|balance|'
      r'thank|date|time|order|table|server|store|address|tel|phone)',
      caseSensitive: false,
    );
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (skip.hasMatch(line)) continue;
      final m = lineRe.firstMatch(line);
      if (m == null) continue;
      final qty = int.tryParse(m.group(1) ?? '') ?? 1;
      final name = m.group(2)!.trim().replaceAll(RegExp(r'\s+'), ' ');
      final price = double.tryParse(m.group(3)!) ?? 0;
      if (name.length < 2 || price <= 0 || price > 9999) continue;
      items.add(ReceiptItem(name: name, price: price, quantity: qty));
    }
    return items;
  }

  static double? _extractTotal(String text) {
    // Look for a line that starts with TOTAL (not SUBTOTAL) followed by a
    // price. Falls back to the last "total ... NN.NN" occurrence.
    final lineRe = RegExp(
      r'^\s*total\b[^0-9\n]*?(\d{1,4}\.\d{2})',
      caseSensitive: false,
      multiLine: true,
    );
    final m = lineRe.firstMatch(text);
    if (m != null) return double.tryParse(m.group(1)!);

    final loose = RegExp(
      r'(?<!sub)\btotal\b[^0-9\n]*?(\d{1,4}\.\d{2})',
      caseSensitive: false,
    ).allMatches(text).toList();
    if (loose.isEmpty) return null;
    return double.tryParse(loose.last.group(1)!);
  }
}
