// Compares ways to search the recipes. It calls the real services, so CI does
// not run it.
//
//   PORT=8099 node scripts/dev_server.mjs &
//   cd bb_app && flutter test evals/search_eval_test.dart \
//     --dart-define=EVAL_SERVER=http://localhost:8099
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/data/recipe_search.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/search/recipe_retriever.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reranker.dart';
import 'same_origin_client.dart';
import 'search_queries.dart';

typedef _Scores = ({double recall, double first, double ndcg});

/// Recall at 5 is measured against the most that 5 results could contain.
_Scores _score(List<String> found, Set<String> right) {
  final top = found.take(5).toList();
  final possible = min(5, right.length);
  double gain(int i) => 1 / (log(i + 2) / ln2);
  final hit = found.indexWhere(right.contains);
  return (
    recall: top.where(right.contains).length / possible,
    first: hit < 0 ? 0 : 1 / (hit + 1),
    ndcg: [
          for (final (i, id) in top.indexed)
            if (right.contains(id)) gain(i),
        ].fold(0.0, (a, b) => a + b) /
        [for (var i = 0; i < possible; i++) gain(i)].reduce((a, b) => a + b),
  );
}

/// Merges ranked lists by position (reciprocal rank fusion), so scores on
/// different scales never have to be compared.
List<T> fuseRanks<T>(Iterable<List<T>> lists, {int k = 60}) {
  final scores = <T, double>{};
  for (final list in lists) {
    for (final (i, item) in list.indexed) {
      scores[item] = (scores[item] ?? 0) + 1 / (k + i + 1);
    }
  }
  return scores.keys.toList()..sort((a, b) => scores[b]!.compareTo(scores[a]!));
}

void main() {
  test('search evaluation', () async {
    for (final id in searchQueries.values.expand((ids) => ids)) {
      expect(SampleRecipes.byId(id), isNotNull, reason: id);
    }
    final url = '$evalServer/api/ai';
    final retriever = RecipeRetriever(
        client: AiProxyClient(baseUrl: url, client: SameOriginClient()));
    final reranker = Reranker(client: SameOriginClient(), proxyUrl: url);
    Future<List<Recipe>> meaning(String q) async =>
        (await retriever.rankByMeaning(q))!;
    Future<List<Recipe>> merged(String q) async =>
        fuseRanks([retriever.rankByWords(q), await meaning(q)]);
    final methods = <String, Future<List<Recipe>> Function(String)>{
      'Every word must match (before)': (q) async => [
            for (final r in SampleRecipes.all)
              if (RecipeQuery(text: q).matchesText(r)) r,
          ],
      'BM25 keywords (offline fallback)': (q) async => retriever.rankByWords(q),
      'Meaning (in the app)': meaning,
      'Meaning merged with keywords': merged,
      'Merged, then reranked': (q) async => (await reranker.rerank<Recipe>(
            query: q,
            documents: (await merged(q)).take(20).toList(),
            toText: (r) => '${r.name}. ${r.summary} ${r.tags.join(', ')}. '
                '${r.equipmentLabels.join(', ')}.',
          ))!,
    };
    final report = <String, Object>{
      'data':
          'Requests and answers written by the developer, not real students',
      'queries': searchQueries.length,
      'recipes': SampleRecipes.all.length,
    };
    final results = <String, Object>{};
    for (final MapEntry(key: label, value: search) in methods.entries) {
      final scores = <_Scores>[];
      final times = <int>[];
      final missed = <String>[];
      for (final MapEntry(key: query, value: right) in searchQueries.entries) {
        final watch = Stopwatch()..start();
        final found = [for (final r in await search(query)) r.id];
        times.add(watch.elapsedMilliseconds);
        scores.add(_score(found, right));
        if (scores.last.recall == 0) missed.add(query);
      }
      times.sort();
      double mean(double Function(_Scores s) f) =>
          (scores.map(f).reduce((a, b) => a + b) / scores.length * 1000)
              .round() /
          1000;
      results[label] = {
        'recall_at_5': mean((s) => s.recall),
        'mrr': mean((s) => s.first),
        'ndcg_at_5': mean((s) => s.ndcg),
        'median_ms': times[times.length ~/ 2],
        'found_nothing_right': missed,
      };
      // ignore: avoid_print
      print('$label: ${jsonEncode(results[label])}');
    }
    report['results'] = results;
    File('evals/results/search.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
          '${const JsonEncoder.withIndent('  ').convert(report)}\n');
  }, timeout: const Timeout(Duration(minutes: 6)));
}
