import 'package:http/http.dart' as http;

import '../../services/ai_proxy_client.dart';

/// Semantic ranking through Pinecone's hosted rerank API. No index is needed.
///
/// Powers "Smart" search on Recipes, so "high-protein breakfast" finds the
/// right recipes even when those words are not in the title.
class PineconeService {
  PineconeService({http.Client? client, String? proxyUrl})
      : _ai = AiProxyClient(client: client, baseUrl: proxyUrl);

  final AiProxyClient _ai;

  bool get isAvailable => _ai.isConfigured;

  /// Returns [documents] ordered by relevance to [query], best first, or null
  /// if they could not be ranked.
  Future<List<T>?> rerank<T>({
    required String query,
    required List<T> documents,
    required String Function(T) toText,
  }) async {
    if (documents.isEmpty || query.trim().isEmpty) return null;

    final body = await _ai.post(
      'rerank',
      {
        'query': query,
        'documents': [
          for (final d in documents) {'text': toText(d)},
        ],
      },
      retries: 0,
    );
    final results = body?['data'];
    if (results is! List || results.isEmpty) return null;

    final order = <int>{
      for (final result in results)
        if (result case {'index': final int i}
            when i >= 0 && i < documents.length)
          i,
      // Keep anything the API left out, after the ranked results.
      for (var i = 0; i < documents.length; i++) i,
    };
    return [for (final i in order) documents[i]];
  }

  void dispose() => _ai.dispose();
}
