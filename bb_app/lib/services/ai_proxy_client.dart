import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Sends JSON to the server-side AI proxy (`api/ai/[provider].mjs`).
///
/// This is the only place that handles timeouts, retries and logging for AI
/// calls. Every method returns null on failure so callers can fall back.
class AiProxyClient {
  AiProxyClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.aiProxyUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _longestWait = Duration(seconds: 5);

  bool get isConfigured => _baseUrl.isNotEmpty;

  /// Returns the assistant's reply from Cohere.
  Future<String?> cohereChat(
    List<Map<String, String>> messages, {
    required double temperature,
    required int maxTokens,
    bool json = false,
    int retries = AppConfig.aiMaxRetries,
  }) async {
    final body = await post(
      'cohere',
      {
        'messages': messages,
        'temperature': temperature,
        'max_tokens': maxTokens,
        if (json) 'response_format': {'type': 'json_object'},
      },
      retries: retries,
    );
    return switch (body) {
      {'message': {'content': [{'text': final String text}, ...]}} =>
        _nonEmpty(text),
      _ => null,
    };
  }

  /// Returns the assistant's reply from Groq.
  Future<String?> groqChat(
    List<Map<String, String>> messages, {
    required double temperature,
    required int maxTokens,
    int retries = AppConfig.aiMaxRetries,
  }) async {
    final body = await post(
      'groq',
      {
        'messages': messages,
        'temperature': temperature,
        'max_tokens': maxTokens,
      },
      retries: retries,
    );
    return switch (body) {
      {'choices': [{'message': {'content': final String text}}, ...]} =>
        _nonEmpty(text),
      _ => null,
    };
  }

  /// Turns recorded speech into text. Returns null when nothing was heard.
  Future<String?> transcribe(Uint8List audio,
      {required String mimeType}) async {
    final body = await _send('transcribe', audio, mimeType, retries: 1);
    return switch (body) {
      {'text': final String text} => _nonEmpty(text),
      _ => null,
    };
  }

  /// Posts [payload] and returns the decoded JSON object.
  ///
  /// Timeouts, connection errors, 429 and 5xx are retried with backoff, or
  /// after the time the provider asks for. Other statuses mean the request
  /// itself is wrong, so they are not.
  Future<Map<String, dynamic>?> post(
    String provider,
    Map<String, dynamic> payload, {
    int retries = AppConfig.aiMaxRetries,
  }) =>
      _send(provider, utf8.encode(jsonEncode(payload)), 'application/json',
          retries: retries);

  Future<Map<String, dynamic>?> _send(
    String provider,
    Uint8List body,
    String contentType, {
    required int retries,
  }) async {
    if (!isConfigured) return null;
    final uri = Uri.parse('$_baseUrl/$provider');

    var wait = Duration.zero;
    for (var attempt = 0; attempt <= retries; attempt++) {
      if (attempt > 0) await Future<void>.delayed(wait);
      wait = Duration(milliseconds: 250 * (1 << attempt));
      try {
        final response = await _client
            .post(
              uri,
              headers: {'Content-Type': contentType},
              body: body,
            )
            .timeout(AppConfig.aiRequestTimeout);
        if (response.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          return decoded is Map<String, dynamic> ? decoded : null;
        }
        _log(provider, 'HTTP ${response.statusCode}');
        if (response.statusCode != 429 && response.statusCode < 500) {
          return null;
        }
        if (num.tryParse(response.headers['retry-after'] ?? '')
            case final seconds?) {
          // Better to answer without the provider than to keep someone waiting.
          if (seconds > _longestWait.inSeconds) return null;
          wait = Duration(milliseconds: (seconds * 1000).ceil());
        }
      } on TimeoutException catch (e) {
        _log(provider, e);
      } on http.ClientException catch (e) {
        _log(provider, e);
      } on FormatException catch (e) {
        _log(provider, e);
        return null;
      }
    }
    return null;
  }

  void dispose() => _client.close();

  static String? _nonEmpty(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static void _log(String provider, Object error) =>
      developer.log('$provider request failed: $error', name: 'AiProxyClient');
}
