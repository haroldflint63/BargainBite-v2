import 'dart:convert';

import 'package:bb_app/services/weather_service.dart';
import 'package:bb_app/v2/data/bb_state.dart';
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

  test('every hand-picked recipe has its own video with a thumbnail', () {
    final urls = SampleRecipes.all.map((r) => r.videoUrl).toList();
    expect(urls.toSet().length, urls.length);
    for (final r in SampleRecipes.all) {
      expect(r.videoThumbnailUrl, isNotNull, reason: r.name);
    }
  });

  test('stovetop and oven recipes are not marked dorm friendly', () {
    expect(MealDbService.isDormFriendly('Heat oil in a skillet.'), isFalse);
    expect(MealDbService.isDormFriendly('Simmer for 10 minutes.'), isFalse);
    expect(MealDbService.isDormFriendly('Preheat the oven.'), isFalse);
    expect(MealDbService.isDormFriendly('Heat oil, add the eggs.'), isFalse);
    expect(MealDbService.isDormFriendly('Make and enjoy'), isFalse);
    expect(
        MealDbService.isDormFriendly(
            'Mix the oats and milk, chill overnight and serve cold.'),
        isTrue);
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

  test('weather icons follow wttr.in codes', () {
    expect(WeatherService.iconFor(113, 'Sunny'), '☀️');
    expect(WeatherService.iconFor(113, 'Clear'), '🌙');
    expect(WeatherService.iconFor(122, 'Overcast'), '☁️');
    expect(WeatherService.iconFor(296, 'Light rain'), '🌧️');
    expect(WeatherService.iconFor(338, 'Heavy snow'), '❄️');
    expect(WeatherService.iconFor(389, 'Thunder'), '⛈️');
  });
}
