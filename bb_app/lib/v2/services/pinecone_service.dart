import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/app_config.dart';

/// Thin client over Pinecone's hosted Rerank inference API.
///
/// No index required — we send a query + a list of document texts and
/// Pinecone returns them ranked by semantic relevance. Used to power the
/// "Smart sort" on the Recipes screen so a search like "high-protein
/// breakfast under 10 minutes" surfaces the right items even when the
/// query words don't literally appear in the recipe title.
///
/// Docs: https://docs.pinecone.io/reference/api/2024-10/inference/rerank
class PineconeService {
  PineconeService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  bool get isAvailable => AppConfig.hasPinecone;

  /// Returns the input [documents] re-ordered by semantic relevance to
  /// [query]. The first element of the returned list is the best match.
  /// Falls back to the original order on any failure (no key, network, etc).
  Future<List<T>> rerank<T>({
    required String query,
    required List<T> documents,
    required String Function(T) toText,
    int? topN,
  }) async {
    if (!isAvailable || documents.isEmpty || query.trim().isEmpty) {
      return documents;
    }

    final docs = documents
        .map((d) => {'text': toText(d).trim()})
        .where((m) => (m['text'] as String).isNotEmpty)
        .toList();
    if (docs.isEmpty) return documents;

    try {
      final res = await _client
          .post(
            Uri.parse(AppConfig.pineconeRerankUrl),
            headers: {
              'Api-Key': AppConfig.pineconeApiKey,
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'X-Pinecone-API-Version': '2024-10',
            },
            body: jsonEncode({
              'model': AppConfig.pineconeRerankModel,
              'query': query,
              'documents': docs,
              'top_n': topN ?? documents.length,
              'return_documents': false,
              'parameters': {'truncate': 'END'},
              'rank_fields': ['text'],
            }),
          )
          .timeout(AppConfig.aiRequestTimeout);

      if (res.statusCode != 200) return documents;

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final data = (body['data'] as List?) ?? const [];
      if (data.isEmpty) return documents;

      final ordered = <T>[];
      final seen = <int>{};
      for (final entry in data) {
        final m = entry as Map<String, dynamic>;
        final idx = (m['index'] as num?)?.toInt();
        if (idx == null || idx < 0 || idx >= documents.length) continue;
        if (seen.add(idx)) ordered.add(documents[idx]);
      }
      // Append any docs Pinecone didn't return so we don't lose results.
      for (var i = 0; i < documents.length; i++) {
        if (!seen.contains(i)) ordered.add(documents[i]);
      }
      return ordered;
    } catch (_) {
      return documents;
    }
  }

  void dispose() => _client.close();
}
