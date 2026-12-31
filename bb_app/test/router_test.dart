import 'dart:convert';
import 'dart:io';

import 'package:bb_app/main.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/screens/recipes/cook_screen.dart';
import 'package:bb_app/v2/screens/recipes/recipe_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  test('every page has its own address, and unknown ones open Home', () {
    expect({for (final p in AppPage.values) p.path},
        hasLength(AppPage.values.length));
    for (final page in AppPage.values) {
      expect(AppPage.at(Uri.parse('https://x.test/${page.path}')), page);
    }
    expect(AppPage.at(Uri.parse('https://x.test/nope')), AppPage.home);
  });

  test('the web host serves the app at every address', () {
    final config =
        jsonDecode(File('web/vercel.json').readAsStringSync()) as Map;
    final served = <String>{
      for (final rule in config['rewrites'] as List)
        if (RegExp(r'^/:page\((.+)\)$').firstMatch('${rule['source']}')
            case final match?)
          ...match[1]!.split('|')
        else
          '${rule['source']}'.substring(1).replaceFirst('/:open*', ''),
    };
    expect(served, {
      for (final page in AppPage.values)
        if (page != AppPage.home) page.path,
    });
  });

  test('every recipe and section has its own address', () {
    final sections = {for (final s in RecipeSection.values) s.name};
    for (final recipe in SampleRecipes.all) {
      expect(sections, isNot(contains(recipe.id)));
      final nav = AppNav()..openRecipe(recipe.id);
      expect(Uri.parse('${nav.address}').pathSegments, ['recipes', recipe.id]);
    }
    for (final (address, page, section, recipes, cooking) in [
      ('/recipes', AppPage.recipes, RecipeSection.discover, <String>[], false),
      (
        '/recipes/pantry',
        AppPage.recipes,
        RecipeSection.pantry,
        <String>[],
        false
      ),
      (
        '/recipes/chia_pudding',
        AppPage.recipes,
        RecipeSection.discover,
        ['chia_pudding'],
        false
      ),
      (
        '/recipes/chia_pudding/cook',
        AppPage.recipes,
        RecipeSection.discover,
        ['chia_pudding'],
        true
      ),
      (
        '/recipes/mdb_52772',
        AppPage.recipes,
        RecipeSection.discover,
        ['mdb_52772'],
        false
      ),
      ('/map', AppPage.map, RecipeSection.discover, <String>[], false),
    ]) {
      final nav = AppNav(Uri.parse('https://x.test$address'));
      expect((nav.page, nav.section, nav.cooking), (page, section, cooking));
      expect(nav.recipes, recipes);
      expect('${nav.address}', address);
    }
    final unknown = AppNav(Uri.parse('https://x.test/recipes/nope'));
    expect('${unknown.address}', '/recipes');
  });

  test('the back button closes one thing at a time', () {
    final nav = AppNav()..open(AppPage.savings);
    void back(String address) => nav.goTo(Uri.parse(address));
    nav
      ..openRecipe('chia_pudding')
      ..openRecipe('pb_oat_bites')
      ..cook('pb_oat_bites', servings: 4);
    expect('${nav.address}', '/recipes/pb_oat_bites/cook');
    back('/recipes/pb_oat_bites');
    expect(nav.recipes, ['chia_pudding', 'pb_oat_bites']);
    expect(nav.cooking, isFalse);
    back('/recipes/chia_pudding');
    expect(nav.recipes, ['chia_pudding']);
    back('/savings');
    expect(nav.recipes, isEmpty);
    expect(nav.page, AppPage.savings);
  });

  testWidgets('the address and the page follow each other', (tester) async {
    tester.view.physicalSize = const Size(1440, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = '/savings';
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Logged meals'), findsNothing);
    expect(find.text('No meals logged'), findsOneWidget);

    final reported = <Object?>[];
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.navigation, (call) async {
      if (call.method == 'routeInformationUpdated') {
        reported.add((call.arguments as Map)['uri']);
      }
      return null;
    });
    await tester.tap(find.text('Profile').first);
    await tester.pump(const Duration(seconds: 1));
    expect(reported, contains('/profile'));

    // The browser's back button.
    await tester.binding.handlePushRoute('/savings');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No meals logged'), findsOneWidget);

    // A recipe opens over the page, and its steps over the recipe.
    tester
        .element(find.text('No meals logged'))
        .read<AppNav>()
        .openRecipe('black_bean_corn_salsa');
    await tester.pumpAndSettle();
    expect(reported.last, '/recipes/black_bean_corn_salsa');
    await tester.tap(find.text('Start cooking'));
    await tester.pumpAndSettle();
    expect(find.byType(CookScreen), findsOneWidget);
    expect(reported.last, '/recipes/black_bean_corn_salsa/cook');
    await tester.binding.handlePushRoute('/recipes/black_bean_corn_salsa');
    await tester.pumpAndSettle();
    expect(find.byType(CookScreen), findsNothing);
    expect(find.byType(RecipePage), findsOneWidget);
    // The arrow in the app.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(RecipePage), findsNothing);
    expect(reported.last, '/savings');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });
}
