import 'dart:convert';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/search/recipe_retriever.dart';
import 'package:bb_app/v2/search/search_request.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../evals/search_queries.dart';

void main() {
  test('reads what a request rules out', () {
    const requests = {
      // Equipment
      'something warm without a stove': ('something warm', 'need a stovetop'),
      'dinner, no oven': ('dinner', 'need an oven'),
      "I don't have a blender, something fruity": (
        'something fruity',
        'need a blender'
      ),
      'cheap dinner that doesn’t need a stove or an oven': (
        'cheap dinner',
        'need a stovetop or an oven'
      ),
      'no-bake peanut butter bites': ('peanut butter bites', 'need an oven'),
      'microwave only': ('', 'need more than a microwave'),
      'I only have a kettle and a fridge': (
        '',
        'need more than a mini fridge and an electric kettle'
      ),
      'vegan kettle only fridge': (
        '',
        'need more than a mini fridge and an electric kettle or are not vegan'
      ),
      'only a microwave, bake something': (
        'bake something',
        'need more than a microwave'
      ),
      'dinner without cooking': ('dinner', 'are heated'),
      // Allergens
      'breakfast without eggs': ('breakfast', 'list egg'),
      'snack, no milk, eggs or nuts': (
        'snack',
        'list milk, egg, peanuts or tree nuts'
      ),
      'dairy-free breakfast': ('breakfast', 'list milk'),
      'pasta w/o cheese': ('pasta', 'list milk'),
      'I have a severe peanut allergy': ('', 'list peanuts'),
      'allergic to milk, eggs': ('', 'list milk or egg'),
      'celiac': ('', 'list wheat'),
      // Foods and diets
      'a burrito with no black beans': ('burrito', 'list black beans'),
      'no pork': ('', 'list pork, bacon or ham'),
      'smoothie, no berries': ('smoothie', 'list blueberries or strawberries'),
      'rice instead of pasta': ('rice', 'list pasta'),
      'sugar-free dessert': ('dessert', 'list sugar, honey or syrup'),
      'vegan dinner': ('dinner', 'are not vegan'),
      'no meat': ('', 'are not vegetarian'),
      'vegan, no soy': ('', 'are not vegan or list soy'),
    };
    requests.forEach((text, expected) {
      final request = SearchRequest(text);
      expect(request.wanted, expected.$1, reason: text);
      expect(
          request.note, startsWith('Leaves out recipes that ${expected.$2}.'),
          reason: text);
    });
  });

  test('does not mistake what is wanted for what is ruled out', () {
    // The microwave and the foods after the comma are wanted.
    for (final (text, wanted, left) in const [
      ('no stove and a microwave', 'microwave', 'need a stovetop'),
      ('no oven, rice', 'rice', 'need an oven'),
      ('no nuts, egg sandwich', 'egg sandwich', 'list peanuts or tree nuts'),
      ('chicken but no rice', 'chicken', 'list rice'),
    ]) {
      final request = SearchRequest(text);
      expect(request.wanted, wanted, reason: text);
      expect(request.note, startsWith('Leaves out recipes that $left.'));
    }
    for (final text in const [
      'peanut butter', //
      'I have no idea what to cook',
      'no more than 2 ingredients',
      'no time to cook',
      'not vegan',
      'not just a microwave',
      'non-fat cottage cheese',
      'just eggs',
      'free food',
      'no',
      '',
    ]) {
      final request = SearchRequest(text);
      expect(request.note, isNull, reason: text);
      expect(request.wanted, text.toLowerCase());
      expect(SampleRecipes.all.every(request.allows), isTrue);
    }
  });

  test('no result breaks the request, whatever the server ranks first',
      () async {
    final offline = RecipeRetriever();
    addTearDown(offline.dispose);
    for (final MapEntry(key: text, value: breaks)
        in {...exclusionQueries, ...unseenExclusionQueries}.entries) {
      final wrong = SampleRecipes.all.where(breaks);
      final right = SampleRecipes.all.where((r) => !breaks(r));
      expect(right, isNotEmpty, reason: text);
      final online = RecipeRetriever(
        client: AiProxyClient(
          baseUrl: 'https://app.test/api/ai',
          client: MockClient((_) async => http.Response(
              jsonEncode({
                'results': [
                  for (final r in [...wrong, ...right]) {'id': r.id},
                ],
              }),
              200)),
        ),
      );
      expect((await online.search(text)).recipes, right, reason: text);
      expect((await offline.search(text)).recipes.where(breaks), isEmpty,
          reason: text);
    }
  });

  test('finds every recipe with the words, also while they are typed', () {
    int found(String text) =>
        SampleRecipes.all.where(SearchRequest(text).matches).length;
    final smoothies =
        SampleRecipes.all.where((r) => r.name.contains('Smoothie')).length;
    expect(smoothies, greaterThan(3));
    for (final text in ['smooth', 'smoothie', 'smoothies', 'any smoothies']) {
      expect(found(text), greaterThanOrEqualTo(smoothies), reason: text);
    }
    expect(found('berries'), found('berry'));
    expect(found(''), SampleRecipes.all.length);
  });

  test('a request that only rules something out needs no ranking', () async {
    final offline = RecipeRetriever();
    addTearDown(offline.dispose);
    final found = await offline.search('no peanuts');
    expect(found.byMeaning, isTrue); // So the page does not blame the server.
    expect(found.recipes, hasLength(greaterThan(50)));

    // Someone who has only a kettle wants to use it.
    final kettle = await offline.search('only have a kettle');
    expect(
        kettle.recipes.take(5).every((r) => r.needs(Equipment.kettle)), isTrue);
  });
}
