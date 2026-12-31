import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Orders documents with a model that Pinecone hosts.
///
/// It made the results worse, so the app does not use it. It is kept so that
/// the comparison can be repeated, and it reads PINECONE_API_KEY from .env.
class Reranker {
  final _client = http.Client();

  late final _key = Platform.environment['PINECONE_API_KEY'] ??
      RegExp(r'^PINECONE_API_KEY=(.+)$', multiLine: true)
          .firstMatch(File('../.env').readAsStringSync())![1]!;

  /// Returns [documents], those that fit [query] best first.
  Future<List<T>> rerank<T>({
    required String query,
    required List<T> documents,
    required String Function(T) toText,
  }) async {
    final response = await _client.post(
      Uri.parse('https://api.pinecone.io/rerank'),
      headers: {
        'Api-Key': _key,
        'Content-Type': 'application/json',
        'X-Pinecone-API-Version': '2024-10',
      },
      body: jsonEncode({
        'model': 'bge-reranker-v2-m3',
        'query': query,
        'documents': [
          for (final d in documents) {'text': toText(d)},
        ],
        'top_n': documents.length,
        'return_documents': false,
        'parameters': {'truncate': 'END'},
        'rank_fields': ['text'],
      }),
    );
    if (response.statusCode != 200) {
      throw HttpException('Pinecone answered ${response.statusCode}');
    }
    final ranked = (jsonDecode(response.body) as Map)['data'] as List;
    return [
      for (final item in ranked) documents[(item as Map)['index'] as int]
    ];
  }

  void dispose() => _client.close();
}
