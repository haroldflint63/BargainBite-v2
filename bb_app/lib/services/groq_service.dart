import 'package:http/http.dart' as http;

import 'ai_proxy_client.dart';

/// Fast one-line hints for the UI.
class GroqService {
  GroqService({http.Client? client, String? proxyUrl})
      : _ai = AiProxyClient(client: client, baseUrl: proxyUrl);

  final AiProxyClient _ai;

  /// Returns a short AI hint, or [fallback] when the AI is unavailable.
  /// Hints are not retried: a late tip is worse than a canned one.
  Future<String> shortHint({
    required String prompt,
    required String fallback,
    int maxSentences = 2,
  }) async {
    final reply = await _ai.groqChat(
      [
        {
          'role': 'system',
          'content':
              'You are BargainByte, an AI helping CSUN students eat well on a '
                  'tight budget using only on-campus dining options. Reply in '
                  'at most $maxSentences short sentences. No markdown, no '
                  'lists.',
        },
        {'role': 'user', 'content': prompt},
      ],
      temperature: 0.4,
      maxTokens: 220,
      retries: 0,
    );
    return reply ?? fallback;
  }

  void dispose() => _ai.dispose();
}
