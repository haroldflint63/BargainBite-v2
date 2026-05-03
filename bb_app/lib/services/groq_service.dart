import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Lightweight Groq client used for fast (sub-second) UI hints
/// like 1-line deal explanations and chat replies.
class GroqService {
  GroqService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Returns a short (<= [maxSentences] sentences) AI explanation.
  /// Falls back to [fallback] on any failure or when no key is configured.
  Future<String> shortHint({
    required String prompt,
    required String fallback,
    int maxSentences = 2,
  }) async {
    if (!AppConfig.hasGroq) return fallback;
    try {
      final reply = await _chat(
        system:
            'You are BargainByte, an AI helping CSUN students eat well on a '
            'tight budget using only on-campus dining options. Reply in at '
            'most $maxSentences short sentences. No markdown, no lists.',
        user: prompt,
      );
      return reply.isEmpty ? fallback : reply;
    } catch (e) {
      if (kDebugMode) debugPrint('GroqService.shortHint failed: $e');
      return fallback;
    }
  }

  /// Generic single-turn chat. Returns assistant text or empty on failure.
  Future<String> _chat({required String system, required String user}) async {
    final uri = Uri.parse(AppConfig.groqBaseUrl);
    final res = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${AppConfig.groqApiKey}',
          },
          body: jsonEncode({
            'model': AppConfig.groqModel,
            'temperature': 0.4,
            'max_tokens': 220,
            'messages': [
              {'role': 'system', 'content': system},
              {'role': 'user', 'content': user},
            ],
          }),
        )
        .timeout(AppConfig.aiRequestTimeout);

    if (res.statusCode >= 400) return '';
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = body['choices'] as List?;
    if (choices == null || choices.isEmpty) return '';
    final msg = (choices.first as Map)['message'] as Map?;
    return ((msg?['content'] as String?) ?? '').trim();
  }

  void dispose() => _client.close();
}
