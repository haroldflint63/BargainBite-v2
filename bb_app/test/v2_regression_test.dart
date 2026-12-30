import 'dart:convert';

import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/services/mealdb_service.dart';
import 'package:bb_app/v2/services/pinecone_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('searching deals does not change what Home features', () {
    final state = BBAppState();
    final best = state.bestDealToday;
    state.setQuery('no such deal');
    expect(state.visibleDeals, isEmpty);
    expect(state.bestDealToday, best);
    expect(state.otherDeals, isNotEmpty);
  });

  test('no two recipes share a video, and each video has a thumbnail', () {
    final withVideo = SampleRecipes.all.where((r) => r.videoUrl != null);
    expect(withVideo, isNotEmpty);
    expect(
        {for (final r in withVideo) r.videoUrl}, hasLength(withVideo.length));
    for (final r in withVideo) {
      expect(r.videoThumbnailUrl, isNotNull, reason: r.name);
    }
  });

  test('an outside recipe is never called dorm friendly by guessing', () {
    expect(MealDbService.equipmentIn('Heat oil in a skillet.'),
        {Equipment.stovetop});
    expect(MealDbService.equipmentIn('Preheat the oven.'), {Equipment.oven});
    // No oven is mentioned, but that does not show that none is needed.
    expect(MealDbService.equipmentIn('Make and enjoy'), isEmpty);
  });

  test('one failed TheMealDB request does not lose the other recipes',
      () async {
    final service = MealDbService(client: MockClient((request) async {
      final q = request.url.queryParameters;
      if (q['c'] == 'Beef' || q['i'] == 'Pasta1') return http.Response('', 500);
      if (q['c'] == 'Seafood') throw http.ClientException('offline');
      if (q['c'] != null) {
        return http.Response(
            jsonEncode({
              'meals': [
                {'idMeal': '${q['c']}1'},
                {'idMeal': '${q['c']}2'},
              ]
            }),
            200);
      }
      return http.Response(
          jsonEncode({
            'meals': [
              {
                'idMeal': q['i'],
                'strMeal': 'Meal',
                'strMealThumb': 'https://example.com/a.jpg',
                'strInstructions': 'Mix and serve.',
              }
            ]
          }),
          200);
    }));
    final results =
        await Future.wait([service.fetchCurated(), service.fetchCurated()]);
    expect(results.first.length, 7);
    expect(results.last, results.first);
  });

  test('TheMealDB being down is reported as an error', () async {
    final service =
        MealDbService(client: MockClient((_) async => http.Response('', 500)));
    await expectLater(service.fetchCurated(), throwsException);
  });

  test('rerank orders by relevance and returns null on failure', () async {
    Future<List<String>?> rank(http.Response response) => PineconeService(
          proxyUrl: 'https://app.test/api/ai',
          client: MockClient((_) async => response),
        ).rerank(query: 'q', documents: ['a', 'b'], toText: (d) => d);

    expect(await rank(http.Response('{"data":[{"index":1},{"index":0}]}', 200)),
        ['b', 'a']);
    expect(await rank(http.Response('', 503)), isNull);
  });
}
