import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../config/app_config.dart';

/// Cohere-powered weekly meal-plan coach. Generates 3-bullet coaching for
/// the week (one paragraph) using Cohere's v2 chat API.
class WeekCoachService {
  WeekCoachService({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<String> coach({
    required String prompt,
    required String fallback,
  }) async {
    if (!AppConfig.hasCohere) return fallback;
    try {
      final res = await _client
          .post(
            Uri.parse('https://api.cohere.com/v2/chat'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${AppConfig.cohereApiKey}',
            },
            body: jsonEncode({
              'model': AppConfig.cohereModel,
              'temperature': 0.55,
              'max_tokens': 160,
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are BargainByte, an AI meal coach for CSUN students. '
                          'Reply with exactly 3 short bullet lines (start each with "• "). '
                          'No markdown headings. Practical, friendly, encouraging.',
                },
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode >= 400) return fallback;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final msg = body['message'] as Map<String, dynamic>?;
      final content = msg?['content'] as List?;
      if (content == null || content.isEmpty) return fallback;
      final text =
          ((content.first as Map?)?['text'] as String? ?? '').trim();
      return text.isEmpty ? fallback : text;
    } catch (e) {
      if (kDebugMode) debugPrint('WeekCoachService failed: $e');
      return fallback;
    }
  }

  void dispose() => _client.close();
}
