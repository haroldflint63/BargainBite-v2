import 'package:http/http.dart' as http;

import '../../services/ai_proxy_client.dart';

/// Three bullets of advice for the week, written by Groq.
class WeekCoachService {
  WeekCoachService({http.Client? client, String? proxyUrl})
      : _ai = AiProxyClient(client: client, baseUrl: proxyUrl);

  final AiProxyClient _ai;

  /// Returns AI advice, or [fallback] when the AI is unavailable.
  Future<String> coach({
    required String prompt,
    required String fallback,
  }) async {
    final reply = await _ai.groqChat(
      [
        {
          'role': 'system',
          'content':
              'You are BargainByte, an AI meal coach for CSUN students. Reply '
                  'with exactly 3 short bullet lines (start each with "• "). '
                  'No markdown headings. Practical, friendly, encouraging.',
        },
        {'role': 'user', 'content': prompt},
      ],
      temperature: 0.4,
      maxTokens: 500,
      retries: 0,
    );
    return reply ?? fallback;
  }

  void dispose() => _ai.dispose();
}
