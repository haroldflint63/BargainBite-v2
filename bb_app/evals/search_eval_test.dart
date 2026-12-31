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
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/search/recipe_retriever.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reranker.dart';
import 'same_origin_client.dart';
import 'search_queries.dart';

typedef _Scores = ({double recall, double first, double ndcg});
typedef _Search = Future<List<Recipe>> Function(String query);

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

/// The search that the app had before: every word must be in the recipe.
bool _hasEveryWord(Recipe r, String query) {
  final text = '${r.name} ${r.summary ?? ''} ${r.tags.join(' ')} '
          '${r.ingredients.join(' ')}'
      .toLowerCase();
  return query.toLowerCase().split(RegExp(r'\s+')).every(text.contains);
}

/// Counts recipes among the first five that the request rules out.
Future<Map<String, int>> _countBroken(
    Map<String, bool Function(Recipe r)> requests, _Search search) async {
  var shown = 0, broken = 0, affected = 0;
  for (final MapEntry(key: query, value: breaks) in requests.entries) {
    final top = (await search(query)).take(5).toList();
    final wrong = top.where(breaks).length;
    shown += top.length;
    broken += wrong;
    if (wrong > 0) affected++;
  }
  return {'shown': shown, 'broken': broken, 'requests_affected': affected};
}

/// The server allows 120 requests a minute, so this asks again later.
Future<T> _patiently<T extends Object>(Future<T?> Function() ask) async {
  for (var i = 0; i < 5; i++) {
    if (await ask() case final answer?) return answer;
    await Future<void>.delayed(const Duration(seconds: 20));
  }
  throw StateError('The server does not answer');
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
    final reranker = Reranker();
    addTearDown(reranker.dispose);
    Future<List<Recipe>> meaning(String q) =>
        _patiently(() => retriever.rankByMeaning(q));
    Future<List<Recipe>> inTheApp(String q) => _patiently(() async {
          final found = await retriever.search(q);
          return found.byMeaning ? found.recipes : null;
        });
    Future<List<Recipe>> merged(String q) async =>
        fuseRanks([retriever.rankByWords(q), await meaning(q)]);
    final methods = <String, _Search>{
      'Every word must match (before)': (q) async => [
            for (final r in SampleRecipes.all)
              if (_hasEveryWord(r, q)) r,
          ],
      'BM25 keywords (offline fallback)': (q) async => retriever.rankByWords(q),
      'Meaning (in the app)': inTheApp,
      'Meaning merged with keywords': merged,
      'Merged, then reranked': (q) async => reranker.rerank<Recipe>(
            query: q,
            documents: (await merged(q)).take(20).toList(),
            toText: (r) => '${r.name}. ${r.summary} ${r.tags.join(', ')}. '
                '${r.equipmentLabels.join(', ')}.',
          ),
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
    final offline = RecipeRetriever();
    addTearDown(offline.dispose);
    final exclusions = <String, Object>{};
    for (final (label, requests) in [
      ('Written by the developer', exclusionQueries),
      ('Written by a language model', unseenExclusionQueries),
    ]) {
      exclusions[label] = {
        'requests': requests.length,
        'whole_request_by_meaning': await _countBroken(requests, meaning),
        'whole_request_by_words':
            await _countBroken(requests, (q) async => retriever.rankByWords(q)),
        'in_the_app': await _countBroken(requests, inTheApp),
        'in_the_app_offline': await _countBroken(
            requests, (q) async => (await offline.search(q)).recipes),
      };
      // ignore: avoid_print
      print('$label: ${jsonEncode(exclusions[label])}');
    }
    report['exclusions'] = exclusions;
    File('evals/results/search.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
          '${const JsonEncoder.withIndent('  ').convert(report)}\n');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
