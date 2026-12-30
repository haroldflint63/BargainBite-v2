import 'dart:convert';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/search/bm25.dart';
import 'package:bb_app/v2/search/recipe_retriever.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

RecipeRetriever _retriever(Map<String, Object> replies,
        [List<String>? asked]) =>
    RecipeRetriever(
      client: AiProxyClient(
        baseUrl: 'https://app.test/api/ai',
        client: MockClient((request) async {
          asked?.add(request.url.pathSegments.last);
          final reply = replies[request.url.pathSegments.last];
          return reply == null
              ? http.Response('', 503)
              : http.Response(jsonEncode(reply), 200);
        }),
      ),
    );

void main() {
  test('BM25 prefers rare words and ignores plurals', () {
    final index =
        Bm25(['rice beans', 'rice lentils', 'rice rice rice'], (String s) => s);
    expect(index.search('some rice with lentil').first, 'rice lentils');
    expect(index.search('the berries'), isEmpty);
    expect(Bm25.wordsIn('Two Berries, tomatoes & hummus'),
        ['two', 'berry', 'tomato', 'hummu']);
    for (final (one, many) in const [
      ('smoothie', 'smoothies'),
      ('sandwich', 'sandwiches'),
      ('peach', 'peaches'),
      ('berry', 'berries'),
      ('pie', 'pies'),
      ('egg', 'eggs'),
    ]) {
      expect(Bm25.wordsIn(one), Bm25.wordsIn(many), reason: many);
    }
  });

  test('works from keywords alone when the server is down', () async {
    final r = await _retriever({}).search('eggs in a tomato skillet');
    expect(r.byMeaning, isFalse);
    expect(r.recipes.first.name, 'Tomato Skillet Eggs');
  });

  test('uses the order the server gives, and asks once per request', () async {
    final asked = <String>[];
    final retriever = _retriever({
      'semantic': {
        'results': [
          {'id': 'mw_lentil_dal'},
          {'id': 'not-a-recipe'},
          {'id': 'st_chickpea_curry'},
        ],
      },
    }, asked);
    for (final request in ['Indian food', 'indian food ']) {
      final r = await retriever.search(request);
      expect(r.byMeaning, isTrue);
      expect(
          r.recipes.map((r) => r.id), ['mw_lentil_dal', 'st_chickpea_curry']);
    }
    expect(asked, ['semantic']);
  });

  test('a recipe that is not allowed never comes back', () async {
    const nuts = {Allergen.peanuts, Allergen.treenuts};
    for (final replies in <Map<String, Object>>[
      {},
      {
        'semantic': {
          'results': [
            {'id': 'trail_mix'},
            {'id': 'greek_salad_box'},
          ],
        },
      },
    ]) {
      final r = await _retriever(replies).search('almonds and cucumber',
          allow: (r) => !(r.allergens ?? Allergen.values).any(nuts.contains));
      expect(r.recipes.map((r) => r.id), isNot(contains('trail_mix')));
      expect(r.recipes, isNotEmpty);
    }
  });
}
