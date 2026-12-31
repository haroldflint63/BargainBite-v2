import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/recipe.dart';
import 'package:bb_app/v2/data/recipe_search.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/recommend/food_option.dart';
import 'package:bb_app/v2/recommend/today_rule.dart';
import 'package:bb_app/v2/screens/meal_plan_screen.dart';
import 'package:bb_app/v2/screens/recipes/recipe_page.dart';
import 'package:bb_app/v2/screens/recipes_screen.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_page.dart';

Forecast _weather({required int feels, int rain = 0}) => Forecast(
      temperature: feels,
      code: 0,
      isDay: true,
      hours: [
        for (var h = 0; h < 24; h++)
          HourForecast(
              hour: h, temperature: feels, feelsLike: feels, rainChance: rain),
      ],
    );

void main() {
  setUp(() => debugNetworkImageHttpClientProvider = onePixelImages);
  Future<void> close(WidgetTester tester) async {
    debugNetworkImageHttpClientProvider = null;
    await TestPage.close(tester);
  }

  for (final width in [390.0, 1280.0]) {
    testWidgets('every section opens from its tab, $width wide',
        (tester) async {
      final page = TestPage(nav: AppNav()..open(AppPage.recipes));
      await page.pump(tester, const RecipesScreen(), size: Size(width, 3000));
      for (final (section, sign) in [
        (RecipeSection.watch, find.textContaining('Each video shows')),
        (RecipeSection.pantry, find.text('Grocery list')),
        (RecipeSection.budget, find.text('Make a plan')),
        (RecipeSection.saved, find.text('No saved recipes')),
        (RecipeSection.chef, find.text('What do you feel like eating?')),
        (RecipeSection.discover, find.textContaining('100 recipes')),
      ]) {
        final tab = find.widgetWithText(Tab, section.label);
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pump(const Duration(seconds: 1));
        expect(page.nav.section, section);
        expect(sign, findsOneWidget, reason: section.label);
      }
      await close(tester);
    });
  }

  test('filters never let a recipe through that needs more', () {
    const rules = FoodRules();
    Iterable<Recipe> found(RecipeQuery query) =>
        SampleRecipes.all.where((r) => query.allows(r, rules));

    expect(found(const RecipeQuery(canUse: {})), isNotEmpty);
    for (final r in found(const RecipeQuery(canUse: {}))) {
      expect(r.requiredEquipment, isEmpty, reason: r.name);
    }
    for (final tool in Equipment.values) {
      final without = Equipment.values.toSet()..remove(tool);
      for (final r in found(RecipeQuery(canUse: without))) {
        expect(r.requiredEquipment.any((g) => g.length == 1 && g[0] == tool),
            isFalse,
            reason: '${r.name} needs ${tool.label}');
      }
    }
    for (final r in found(const RecipeQuery(noCooking: true))) {
      expect(r.requiredEquipment.expand((g) => g).any((e) => e.heats), isFalse,
          reason: r.name);
    }
    expect(found(const RecipeQuery(meal: 'dessert')).length,
        greaterThanOrEqualTo(8));

    // Equipment that is not known passes no filter on it.
    const unknown =
        Recipe(id: 'x', name: 'X', imageUrl: '', items: [], method: []);
    for (final query in const [
      RecipeQuery(noCooking: true),
      RecipeQuery(microwave: true),
      RecipeQuery(canUse: {...Equipment.values}),
    ]) {
      expect(query.allows(unknown, rules), isFalse);
    }
    expect(unknown.difficulty, isNull);
  });

  test('similar recipes share food and fit the profile', () {
    final rules = FoodRules(
        diet: Diet.vegan, equipment: {Equipment.microwave, Equipment.fridge});
    for (final recipe in SampleRecipes.all) {
      final related = relatedRecipes(recipe, rules);
      expect(related, isNot(contains(recipe)));
      for (final r in related) {
        expect(rules.allows(r), isTrue, reason: r.name);
        final foods = {for (final i in recipe.items) i.foodId};
        expect(r.items.any((i) => foods.contains(i.foodId)), isTrue);
      }
    }
  });

  testWidgets('choosing equipment narrows the list', (tester) async {
    final page = TestPage(nav: AppNav()..open(AppPage.recipes));
    await page.pump(tester, const RecipesScreen(),
        size: const Size(1280, 3000));
    await tester.tap(find.text('Equipment'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'No appliances'));
    await tester.pump();
    await tester.tap(find.text('Show recipes'));
    await tester.pumpAndSettle();
    final expected =
        SampleRecipes.all.where((r) => r.canMakeWith(const {}) == true).length;
    expect(find.text('$expected recipes'), findsOneWidget);
    expect(find.text('Equipment: 0 of 8'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pump();
    expect(find.text('100 recipes'), findsOneWidget);
    await close(tester);
  });

  testWidgets('without the server, the search compares words and says so',
      (tester) async {
    final page = TestPage(nav: AppNav()..open(AppPage.recipes));
    await page.pump(tester, const RecipesScreen(),
        size: const Size(1280, 3000));
    // No recipe has every one of these words.
    await tester.enterText(find.byType(TextField), 'cold soup for a hot day');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.textContaining('only compared words'), findsOneWidget);
    expect(find.textContaining('Gazpacho'), findsWidgets);

    await tester.tap(find.text('Clear filters'));
    await tester.pump();
    expect(find.textContaining('only compared words'), findsNothing);
    await close(tester);
  });

  testWidgets('a search leaves out what the student rules out, and says so',
      (tester) async {
    final page = TestPage(nav: AppNav()..open(AppPage.recipes));
    await page.pump(tester, const RecipesScreen(),
        size: const Size(1280, 3000));
    final without = SampleRecipes.all
        .where((r) => !r.allergens!.contains(Allergen.peanuts))
        .length;
    await tester.enterText(find.byType(TextField), 'no peanuts');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('$without recipes'), findsOneWidget);
    expect(find.textContaining('Leaves out recipes that list peanuts.'),
        findsOneWidget);
    expect(find.textContaining('Peanut'), findsNothing);
    expect(find.textContaining('only compared words'), findsNothing);
    await close(tester);
  });

  test('today’s suggestions follow the timetable, then the weather', () async {
    Future<BBAppState> at(int hour, Forecast forecast) async {
      final state = BBAppState(
          forecast: FixedForecast(forecast),
          clock: () => DateTime(2026, 9, 19, hour)); // A Saturday.
      await state.refreshForecast();
      return state;
    }

    final stew =
        FoodOption.recipe(SampleRecipes.all.firstWhere((r) => r.heated!));
    final salad =
        FoodOption.recipe(SampleRecipes.all.firstWhere((r) => !r.heated!));

    final hot = TodayRule.weather(await at(12, _weather(feels: 95)))!;
    expect(hot.note, contains('95°F'));
    expect((hot.suits(salad), hot.suits(stew)), (true, false));
    final cold = TodayRule.weather(await at(12, _weather(feels: 48)))!;
    expect((cold.suits(salad), cold.suits(stew)), (false, true));
    final wet = TodayRule.weather(await at(12, _weather(feels: 70, rain: 80)))!;
    expect(wet.note, contains('80%'));
    expect(wet.suits(stew), isTrue);
    final mild = await at(12, _weather(feels: 70));
    expect(TodayRule.weather(mild), isNull);
    expect(TodayRule.beforeClass(mild), isNull);

    // COMP 110 is at 9 on Monday in the example schedule.
    final monday = BBAppState(clock: () => DateTime(2026, 9, 14, 8, 15));
    final soon = TodayRule.beforeClass(monday)!;
    expect(soon.note, contains('starts in 45 minutes'));
    expect(soon.suits(FoodOption.recipe(SampleRecipes.byId('trail_mix')!)),
        isTrue);
  });

  testWidgets('servings change the amounts and the total', (tester) async {
    final recipe = SampleRecipes.byId('black_bean_corn_salsa')!;
    final page = TestPage();
    await page.pump(tester, RecipePage(recipe), size: const Size(1280, 3000));
    expect(page.state.recent, [recipe.id]);
    expect(find.text(recipe.items.first.text), findsOneWidget);

    for (var i = 0; i < recipe.servings!; i++) {
      await tester.tap(find.byTooltip('One serving more'));
      await tester.pump();
    }
    expect(find.text('${recipe.servings! * 2} servings'), findsOneWidget);
    expect(find.text(recipe.items.first.text), findsNothing);
    expect(
        find.text(
            'About \$${(recipe.estimatedCost! * recipe.servings! * 2).toStringAsFixed(2)}'),
        findsOneWidget);
    expect(find.textContaining('The steps, times and pan sizes are for'),
        findsOneWidget);

    await tester.tap(find.text('Start cooking'));
    expect(page.nav.cooking, isTrue);
    expect(page.nav.servings, recipe.servings! * 2);
    await close(tester);
  });

  testWidgets('a recipe goes to the plan and to the grocery list',
      (tester) async {
    final recipe = SampleRecipes.byId('mw_soup_beans_greens')!;
    final page = TestPage();
    await page.pump(tester, RecipePage(recipe), size: const Size(1280, 3000));

    await tester.tap(find.text('Add to meal plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Now planned').first);
    await tester.pumpAndSettle();
    expect(page.state.picks.single.recipeId, recipe.id);
    expect(page.state.weekPlan.dormMeals.where((m) => m.picked), hasLength(1));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(page.state.picks, isEmpty);

    await tester.tap(find.text('Add to grocery list'));
    await tester.pumpAndSettle();
    expect(page.state.shopping, isNotEmpty);
    await tester.tap(find.text('See the list'));
    expect(page.nav.section, RecipeSection.pantry);

    await page.pump(tester, const RecipesScreen(),
        size: const Size(1280, 3000));
    final first = page.state.shopping.first;
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    await tester.tap(find.text('Move 1 bought item to my pantry'));
    await tester.pump();
    expect(page.state.pantryFoods, {first.foodId});
    expect(page.state.shopping.any((s) => s.sameAs(first)), isFalse);
    await close(tester);
  });

  testWidgets('a recipe that no longer fits is explained, not hidden',
      (tester) async {
    final page = TestPage();
    page.state
      ..pickMeal(const MealPick(
          day: 0, meal: 'Dinner', recipeId: 'mw_soup_beans_greens'))
      ..setRules(equipment: {Equipment.kettle});
    await page.pump(tester, const MealPlanScreen(),
        size: const Size(800, 3000));
    expect(
        find.textContaining('was left out of Monday, dinner'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pump();
    expect(page.state.picks, isEmpty);
    await close(tester);
  });

  testWidgets('a question for the AI chef is answered on the Ask page',
      (tester) async {
    final page = TestPage(
        nav: AppNav()..open(AppPage.recipes, section: RecipeSection.chef));
    await page.pump(tester, const RecipesScreen());
    await tester.tap(find.text('What can I cook with my pantry?'));
    await tester.pump(const Duration(seconds: 2));
    expect(page.nav.page, AppPage.ask);
    expect(page.ask.turns.single.question, 'What can I cook with my pantry?');
    await close(tester);
  });
}
