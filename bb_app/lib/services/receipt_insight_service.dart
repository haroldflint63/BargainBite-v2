import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'ocr_service.dart';

/// Strongly-typed insight bundle returned to the UI after a receipt is
/// analysed. Always non-null — every field has a sensible default so the UI
/// can render without null-checks.
class ReceiptInsights {
  ReceiptInsights({
    required this.classifiedItems,
    required this.categoryTotals,
    required this.summary,
    required this.suggestions,
    this.usedFallback = false,
  });

  /// Items with `category` populated (e.g. "Burgers", "Drinks", "Sides").
  final List<ReceiptItem> classifiedItems;

  /// Spend grouped by category, sorted high → low.
  final List<MapEntry<String, double>> categoryTotals;

  /// One-paragraph natural-language overview of the receipt.
  final String summary;

  /// 1–3 actionable money-saving recommendations.
  final List<String> suggestions;

  final bool usedFallback;

  String get topCategory =>
      categoryTotals.isEmpty ? 'Uncategorized' : categoryTotals.first.key;

  double get totalSpend =>
      classifiedItems.fold<double>(0, (sum, it) => sum + it.lineTotal);

  int get itemCount => classifiedItems.length;
}

/// Uses the Cohere Chat API to (1) categorise each receipt line item and
/// (2) generate a short natural-language summary plus saving suggestions.
///
/// Falls back to a deterministic rule-based classifier when Cohere isn't
/// configured or the call fails — the UI is always populated.
class ReceiptInsightService {
  ReceiptInsightService({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static const String _logName = 'bb_app.ReceiptInsightService';

  final http.Client _http;

  bool get isLlmEnabled => AppConfig.hasCohere;

  /// Analyse a parsed receipt result and return enriched insights.
  Future<ReceiptInsights> analyse(ReceiptScanResult receipt) async {
    if (receipt.items.isEmpty) {
      return ReceiptInsights(
        classifiedItems: const [],
        categoryTotals: const [],
        summary:
            'We could not detect any line items. Try a sharper photo with the '
            'receipt flat against a contrasting background.',
        suggestions: const [],
        usedFallback: true,
      );
    }

    if (AppConfig.hasCohere) {
      try {
        final llm = await _runLlm(receipt);
        if (llm != null) return llm;
      } catch (e, st) {
        developer.log(
          'Cohere insight call failed; using rule-based classifier',
          name: _logName,
          error: e,
          stackTrace: st,
        );
      }
    }
    return _ruleBasedAnalyse(receipt);
  }

  // ---------- LLM path ----------

  Future<ReceiptInsights?> _runLlm(ReceiptScanResult receipt) async {
    final itemsForPrompt = receipt.items
        .asMap()
        .entries
        .map((e) =>
            '${e.key + 1}. ${e.value.name} — \$${e.value.price.toStringAsFixed(2)} '
            '(qty ${e.value.quantity})')
        .join('\n');

    final prompt = '''
You are an expert receipt analyser for a college-student food-deals app.
Given the line items below, return STRICT JSON only — no prose, no markdown
fences — with this exact shape:

{
  "items": [
    {"index": 1, "category": "Burgers", "isFood": true},
    ...
  ],
  "summary": "1-2 sentence overview of what was purchased and the total.",
  "suggestions": [
    "Up to 3 short, concrete tips for saving money next time."
  ]
}

Categories must be one of:
Burgers, Pizza, Mexican, Sandwiches, Salads, Asian, Breakfast, Sides,
Drinks, Desserts, Snacks, Groceries, Other.

Items:
$itemsForPrompt

Receipt total: \$${receipt.total.toStringAsFixed(2)}.
''';

    final body = jsonEncode({
      'model': AppConfig.cohereModel,
      'messages': [
        {'role': 'user', 'content': prompt},
      ],
      'temperature': 0.2,
      'max_tokens': 600,
      'response_format': {'type': 'json_object'},
    });

    final headers = {
      'Authorization': 'Bearer ${AppConfig.cohereApiKey}',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final uri = Uri.parse(AppConfig.cohereBaseUrl);

    Object? lastError;
    for (var attempt = 0; attempt <= AppConfig.aiMaxRetries; attempt++) {
      try {
        final response = await _http
            .post(uri, headers: headers, body: body)
            .timeout(AppConfig.aiRequestTimeout);

        if (response.statusCode == 200) {
          return _parseLlmResponse(receipt, response.body);
        }
        if (response.statusCode == 401 || response.statusCode == 403) {
          developer.log(
            'Cohere auth failed (${response.statusCode}). Check COHERE_API_KEY.',
            name: _logName,
          );
          return null;
        }
        lastError = 'HTTP ${response.statusCode}';
      } on TimeoutException catch (e) {
        lastError = e;
      } on http.ClientException catch (e) {
        lastError = e;
      }
      if (attempt < AppConfig.aiMaxRetries) {
        await Future<void>.delayed(
            Duration(milliseconds: 250 * (1 << attempt)));
      }
    }
    developer.log(
      'Cohere insight failed after retries: $lastError',
      name: _logName,
    );
    return null;
  }

  static ReceiptInsights? _parseLlmResponse(
    ReceiptScanResult receipt,
    String body,
  ) {
    try {
      final outer = jsonDecode(body) as Map<String, dynamic>;
      final content = outer['message']?['content'];
      if (content is! List || content.isEmpty) return null;
      final first = content.first as Map<String, dynamic>;
      final text = first['text'] as String?;
      if (text == null || text.isEmpty) return null;

      final json = jsonDecode(text) as Map<String, dynamic>;
      final itemsJson = (json['items'] as List?) ?? const [];
      final summary = (json['summary'] as String?)?.trim() ?? '';
      final suggestions = ((json['suggestions'] as List?) ?? const [])
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .take(3)
          .toList();

      // Index → {category, isFood}
      final byIndex = <int, Map<String, dynamic>>{
        for (final raw in itemsJson)
          if (raw is Map<String, dynamic> && raw['index'] is int)
            (raw['index'] as int): raw,
      };

      final classified = <ReceiptItem>[];
      for (var i = 0; i < receipt.items.length; i++) {
        final meta = byIndex[i + 1];
        classified.add(receipt.items[i].copyWith(
          category: (meta?['category'] as String?)?.trim() ?? 'Other',
          isFood: meta?['isFood'] as bool? ?? true,
        ));
      }

      return ReceiptInsights(
        classifiedItems: classified,
        categoryTotals: _aggregate(classified),
        summary: summary.isEmpty ? _defaultSummary(classified) : summary,
        suggestions: suggestions,
      );
    } catch (e, st) {
      developer.log(
        'Failed to parse Cohere insight JSON',
        name: _logName,
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  // ---------- Rule-based fallback ----------

  ReceiptInsights _ruleBasedAnalyse(ReceiptScanResult receipt) {
    final classified = receipt.items
        .map((it) => it.copyWith(category: _heuristicCategory(it.name)))
        .toList();
    final totals = _aggregate(classified);
    final suggestions = <String>[
      if (totals.isNotEmpty &&
          totals.first.value > receipt.total * 0.5)
        'Most of this receipt was ${totals.first.key.toLowerCase()} — '
            'check the deals tab for cheaper alternatives.',
      if (classified.any((it) => it.name.toLowerCase().contains('drink') ||
          it.name.toLowerCase().contains('soda') ||
          it.name.toLowerCase().contains('coke')))
        'Skip the drink and bring a refillable bottle to save \$2–\$3 per visit.',
      if (receipt.total > 15)
        'You spent \$${receipt.total.toStringAsFixed(2)} — set a daily food '
            'budget alert to keep weekly costs under control.',
    ];
    return ReceiptInsights(
      classifiedItems: classified,
      categoryTotals: totals,
      summary: _defaultSummary(classified),
      suggestions: suggestions,
      usedFallback: true,
    );
  }

  static String _heuristicCategory(String name) {
    final n = name.toLowerCase();
    if (n.contains('burger') || n.contains('whopper')) return 'Burgers';
    if (n.contains('pizza') || n.contains('slice')) return 'Pizza';
    if (n.contains('taco') ||
        n.contains('burrito') ||
        n.contains('quesadilla') ||
        n.contains('nachos')) {
      return 'Mexican';
    }
    if (n.contains('sandwich') || n.contains('sub') || n.contains('wrap')) {
      return 'Sandwiches';
    }
    if (n.contains('salad') || n.contains('bowl')) return 'Salads';
    if (n.contains('teriyaki') ||
        n.contains('thai') ||
        n.contains('rice') ||
        n.contains('noodle')) {
      return 'Asian';
    }
    if (n.contains('coffee') ||
        n.contains('latte') ||
        n.contains('soda') ||
        n.contains('coke') ||
        n.contains('drink') ||
        n.contains('water') ||
        n.contains('juice')) {
      return 'Drinks';
    }
    if (n.contains('cookie') ||
        n.contains('brownie') ||
        n.contains('cake') ||
        n.contains('ice cream')) {
      return 'Desserts';
    }
    if (n.contains('fries') ||
        n.contains('chips') ||
        n.contains('rings')) {
      return 'Sides';
    }
    if (n.contains('bagel') ||
        n.contains('muffin') ||
        n.contains('breakfast') ||
        n.contains('pancake') ||
        n.contains('eggs')) {
      return 'Breakfast';
    }
    return 'Other';
  }

  static List<MapEntry<String, double>> _aggregate(List<ReceiptItem> items) {
    final totals = <String, double>{};
    for (final it in items) {
      final key = it.category ?? 'Other';
      totals[key] = (totals[key] ?? 0) + it.lineTotal;
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  static String _defaultSummary(List<ReceiptItem> items) {
    if (items.isEmpty) return 'No items detected.';
    final total = items.fold<double>(0, (s, it) => s + it.lineTotal);
    return 'Detected ${items.length} item${items.length == 1 ? '' : 's'} '
        'totalling \$${total.toStringAsFixed(2)}.';
  }
}
