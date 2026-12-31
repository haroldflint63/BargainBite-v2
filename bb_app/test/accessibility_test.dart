import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/recommend/recommender.dart';
import 'package:bb_app/v2/widgets/why_panel.dart';
import 'package:bb_app/v2/screens/ask/ask_recipe_panel.dart';
import 'package:bb_app/v2/screens/home_screen.dart';
import 'package:bb_app/v2/screens/map/map_layers.dart';
import 'package:bb_app/v2/screens/map/venue_pins.dart';
import 'package:bb_app/v2/screens/meal_plan/course_form.dart';
import 'package:bb_app/v2/screens/meal_plan/import_schedule_sheet.dart';
import 'package:bb_app/v2/screens/recipes/add_food_panel.dart';
import 'package:bb_app/v2/screens/recipes/add_to_plan_panel.dart';
import 'package:bb_app/v2/screens/recipes/equipment_panel.dart';
import 'package:bb_app/v2/screens/recipes/log_meal_panel.dart';
import 'package:bb_app/v2/widgets/deal_card.dart';
import 'package:bb_app/v2/widgets/focus_ring.dart';
import 'package:bb_app/v2/widgets/outside_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/faint_text.dart';
import 'support/pump_page.dart';

const _recipe = 'r_overnight_oats';

/// Every page, each part of Recipes, a recipe and its cooking steps.
final _pages = <String, void Function(AppNav nav)>{
  for (final page in AppPage.values) page.label: (nav) => nav.open(page),
  for (final section in RecipeSection.values.skip(1))
    'Recipes, ${section.label}': (nav) =>
        nav.open(AppPage.recipes, section: section),
  'A recipe': (nav) => nav.openRecipe(_recipe),
  'Cooking': (nav) => nav.cook(_recipe),
};

/// Every panel.
final _panels = <String, void Function(BuildContext context)>{
  'Add a class': CourseForm.show,
  'Import a schedule': ImportScheduleSheet.show,
  'Add food': AddFoodPanel.show,
  'Equipment': (context) => EquipmentPanel.show(context, null),
  'Log a meal': LogMealPanel.show,
  'Add to the plan': (context) =>
      AddToPlanPanel.show(context, SampleRecipes.byId(_recipe)!),
  'Ask about a recipe': (context) =>
      AskRecipePanel.show(context, SampleRecipes.byId(_recipe)!),
  'A deal': (context) =>
      DealSheet.show(context, context.read<BBAppState>().deals.first),
  'Why recommended': (context) => WhyPanel.show(
      context, Recommender(context.read<BBAppState>()).recommend().items.first),
  'Map layers': (context) => showLayerPanel(context, {MapLayer.deals}, () {}),
};

Future<TestPage> _open(
  WidgetTester tester,
  void Function(AppNav nav) open, {
  Size size = const Size(390, 844),
  bool dark = false,
  double textSize = 1,
}) async {
  debugNetworkImageHttpClientProvider = onePixelImages;
  final app = TestPage();
  if (dark) app.state.toggleDarkMode();
  app.state.setTextSize(textSize);
  open(app.nav);
  await app.pumpApp(tester, size: size);
  return app;
}

/// Shows a panel over Home.
Future<void> _openPanel(
  WidgetTester tester,
  void Function(BuildContext context) show, {
  Size size = const Size(390, 844),
  bool dark = false,
  double textSize = 1,
}) async {
  await _open(tester, (_) {}, size: size, dark: dark, textSize: textSize);
  show(tester.element(find.byType(HomeScreen)));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  // The ring follows one frame after the focus.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Where the ring around the control with the keyboard focus is.
Rect? _ring(WidgetTester tester) =>
    tester.state<FocusRingState>(find.byType(FocusRing)).ring.value;

final _hasFocus = find.byElementPredicate(
    (e) => e == FocusManager.instance.primaryFocus?.context);

/// The control or page that has the keyboard focus.
Finder _focused(Type kind) =>
    find.ancestor(of: _hasFocus, matching: find.byType(kind));

/// The first words on the control that has the keyboard focus.
String? _focusedText(WidgetTester tester) => tester
    .widget<Text>(
        find.descendant(of: _hasFocus, matching: find.byType(Text)).first)
    .data;

Future<void> _close(WidgetTester tester) async {
  await TestPage.close(tester);
  debugNetworkImageHttpClientProvider = null;
}

/// Everything a screen reader can reach, in order.
List<SemanticsNode> _nodes(WidgetTester tester) {
  final found = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    found.add(node);
    node
        .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
        .forEach(visit);
  }

  visit(tester
      .binding.renderViews.single.owner!.semanticsOwner!.rootSemanticsNode!);
  return found;
}

/// Texts that do not show all their words, or break one in the middle.
Set<String> _cutTexts(WidgetTester tester) {
  final cut = <String>{};
  void visit(RenderObject object) {
    if (object is RenderParagraph && object.hasSize && !object.size.isEmpty) {
      final text = object.text.toPlainText(includePlaceholders: false);
      final width = object.size.width;
      if (object.getMaxIntrinsicHeight(width) > object.size.height + 1 ||
          object.didExceedMaxLines) {
        cut.add('cut off: $text');
      } else if (object.softWrap &&
          object.getMinIntrinsicWidth(double.infinity) > width + 1) {
        cut.add('word broken: $text');
      }
    }
    object.visitChildrenForSemantics(visit);
  }

  visit(tester.binding.renderViews.single);
  return cut;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFiles();
  });

  group('each page has one title and separate controls:', () {
    for (final MapEntry(key: name, value: open) in _pages.entries) {
      for (final size in const [Size(390, 844), Size(1280, 900)]) {
        testWidgets('$name at ${size.width.round()}', (tester) async {
          final handle = tester.ensureSemantics();
          await _open(tester, open, size: size);

          final nodes = _nodes(tester);
          final titles = [
            for (final n in nodes)
              if (n.getSemanticsData().headingLevel == 1) n.label,
          ];
          expect(titles, hasLength(1), reason: 'level 1 headings');
          for (final node in nodes) {
            final data = node.getSemanticsData();
            expect(data.hasFlag(SemanticsFlag.isHeader), data.headingLevel > 0,
                reason: '"${data.label}" is a page header, not a heading');
            expect(data.label.isNotEmpty && data.label == data.tooltip, isFalse,
                reason: '"${data.label}" is said twice');
          }

          void noButtonInside(SemanticsNode node, String? button) {
            final data = node.getSemanticsData();
            final isButton = data.hasFlag(SemanticsFlag.isButton);
            expect(isButton && button != null, isFalse,
                reason: '"${data.label}" is inside "$button"');
            // Its parts are read as one.
            if (node.mergeAllDescendantsIntoThisNode) return;
            node.visitChildren((child) {
              noButtonInside(child, isButton ? data.label : button);
              return true;
            });
          }

          noButtonInside(nodes.first, null);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await _close(tester);
          handle.dispose();
        });
      }
    }
  });

  testWidgets('a page that is fading out is not read any more', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester, (_) {}, size: const Size(1280, 900));
    app.nav.open(AppPage.savings);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.byType(HomeScreen), findsOneWidget, reason: 'still fading');
    expect([
      for (final node in _nodes(tester))
        if (node.getSemanticsData().headingLevel == 1) node.label,
    ], [
      'Savings'
    ]);
    await _close(tester);
    handle.dispose();
  });

  group('text stands out from what is behind it, and buttons are big enough:',
      () {
    // High enough for the whole page.
    for (final size in const [Size(390, 6000), Size(1280, 4000)]) {
      for (final MapEntry(key: name, value: open) in _pages.entries) {
        for (final dark in [false, true]) {
          testWidgets(
              '$name at ${size.width.round()}, ${dark ? 'dark' : 'light'}',
              (tester) async {
            final handle = tester.ensureSemantics();
            await _open(tester, open, size: size, dark: dark);
            expect(await faintTexts(tester), isEmpty);
            await expectLater(
                tester,
                meetsGuideline(const MinimumTapTargetGuideline(
                    size: Size(44, 44),
                    link: 'https://www.w3.org/TR/WCAG22/')));
            await _close(tester);
            handle.dispose();
          });
        }
      }
    }
  });

  testWidgets('a text or an icon that is hard to see is found', (tester) async {
    const grey = Color(0xFF8A8A8A); // 3.45 on white.
    const pale = Color(0xFFBBBBBB); // 1.92 on white.
    await tester.pumpWidget(MaterialApp(
      home: Material(
        color: Colors.white,
        child: Column(children: [
          const Text('fine', style: TextStyle(color: Colors.black)),
          const Text('small', style: TextStyle(color: grey, fontSize: 18)),
          const Text('large', style: TextStyle(color: grey, fontSize: 24)),
          const Text.rich(TextSpan(
            text: 'one part ',
            style: TextStyle(color: Colors.black),
            children: [TextSpan(text: 'of it', style: TextStyle(color: grey))],
          )),
          const Opacity(
            opacity: 0.4,
            child: Text('faded', style: TextStyle(color: Colors.black)),
          ),
          const Opacity(opacity: 0, child: Text('hidden')),
          const TextField(
            decoration: InputDecoration(
                hintText: 'hint', hintStyle: TextStyle(color: grey)),
          ),
          TextField(
            controller: TextEditingController(text: 'typed'),
            style: const TextStyle(color: grey),
          ),
          const FilledButton(onPressed: null, child: Text('inactive')),
          const Icon(Icons.circle, color: grey),
          const Icon(Icons.square, color: pale),
        ]),
      ),
    ));
    expect({
      for (final text in await faintTexts(tester)) text.split(' has ').first,
    }, {
      '"small"',
      '"of it"',
      '"faded"',
      '"hint"',
      '"typed"',
      'icon ${Icons.square.codePoint.toRadixString(16)}',
    });
  });

  testWidgets('each pin on the map can be tapped', (tester) async {
    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      await _open(tester, (nav) => nav.open(AppPage.map), size: size);
      final pins = find.descendant(
          of: find.byType(VenuePins),
          matching: find.byTooltip(RegExp(', (open|closed)')));
      // All but the three in student housing, which is a long walk away.
      expect(pins.hitTestable(), findsNWidgets(CsunDining.venues.length - 3),
          reason: '$size');
      await _close(tester);
    }
  });

  group('text at 200% on a phone is not cut off:', () {
    for (final MapEntry(key: name, value: open) in _pages.entries) {
      testWidgets(name, (tester) async {
        await _open(tester, open, size: const Size(390, 6000), textSize: 2);
        expect(_cutTexts(tester), isEmpty);
        await _close(tester);
      });
    }
  });

  group('a panel', () {
    for (final MapEntry(key: name, value: show) in _panels.entries) {
      for (final (width, textSize) in const [(390.0, 2.0), (320.0, 1.0)]) {
        testWidgets('is not cut off at $width, text ×$textSize: $name',
            (tester) async {
          await _openPanel(tester, show,
              size: Size(width, 6000), textSize: textSize);
          expect(find.byTooltip('Close'), findsOneWidget);
          expect(_cutTexts(tester), isEmpty);
          await _close(tester);
        });
      }

      for (final dark in [false, true]) {
        testWidgets('has clear text and big buttons, dark $dark: $name',
            (tester) async {
          final handle = tester.ensureSemantics();
          await _openPanel(tester, show,
              size: const Size(390, 6000), dark: dark);
          expect(await faintTexts(tester), isEmpty);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(
              tester,
              meetsGuideline(const MinimumTapTargetGuideline(
                  size: Size(44, 44), link: 'https://www.w3.org/TR/WCAG22/')));
          await _close(tester);
          handle.dispose();
        });
      }
    }

    testWidgets('closes with its button', (tester) async {
      await _openPanel(tester, _panels.values.first);
      await tester.tap(find.byTooltip('Close'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byTooltip('Close'), findsNothing);
      await _close(tester);
    });
  });

  group('the keyboard alone is enough:', () {
    const wide = Size(1280, 900);

    testWidgets('Tab goes through the menu, then down the page',
        (tester) async {
      await _open(tester, (nav) => nav.open(AppPage.recipes), size: wide);
      final expected = [
        'Skip to content',
        for (final page in AppPage.values)
          if (page.listed) page.label,
        'Discover',
        'Watch and cook',
      ];
      final order = <String?>[];
      for (final _ in expected) {
        await _press(tester, LogicalKeyboardKey.tab);
        order.add(_focusedText(tester));
      }
      expect(order, expected);
      await _close(tester);
    });

    testWidgets('the first link skips the menu', (tester) async {
      await _open(tester, (nav) => nav.open(AppPage.recipes), size: wide);
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.enter);
      await _press(tester, LogicalKeyboardKey.tab);
      expect(_focusedText(tester), 'Discover');
      await _close(tester);
    });

    testWidgets('a ring shows where the focus is', (tester) async {
      await _open(tester, (_) {}, size: wide);
      expect(_ring(tester), isNull);

      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.tab);
      final link = tester.getRect(_focused(InkWell));
      expect(_ring(tester)!.overlaps(link), isTrue);

      // Not for a mouse or a finger.
      await tester.tapAt(const Offset(1270, 890));
      await tester.pump();
      await tester.pump();
      expect(_ring(tester), isNull);
      Focus.of(tester.element(find.text('Deals'))).requestFocus();
      await tester.pump();
      await tester.pump();
      expect(_ring(tester), isNull);
      await _close(tester);
    });

    testWidgets('the cooking page works with keys and shows no ring around it',
        (tester) async {
      await _open(tester, (nav) => nav.cook(_recipe), size: wide);
      expect(find.text('Gather your ingredients'), findsOneWidget);
      await _press(tester, LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Step 1 of'), findsOneWidget);
      expect(_ring(tester), isNull);
      await _close(tester);
    });

    for (final size in const [wide, Size(390, 844)]) {
      testWidgets('the focus moves to an opened page at ${size.width}',
          (tester) async {
        await _open(tester, (_) {}, size: size);
        await tester.tap(find.text('Recipes').first);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await _press(tester, LogicalKeyboardKey.tab);
        expect(_focusedText(tester), 'Discover');
        await _close(tester);
      });
    }

    testWidgets('Escape closes a panel and returns to its button',
        (tester) async {
      await _open(tester, (nav) => nav.open(AppPage.plan), size: wide);
      final button = Focus.of(tester.element(find.text('Add class')));
      button.requestFocus();
      await tester.pump();
      await _press(tester, LogicalKeyboardKey.enter);
      expect(find.byType(CourseForm), findsOneWidget);
      await _press(tester, LogicalKeyboardKey.escape);
      expect(find.byType(CourseForm), findsNothing);
      expect(button.hasPrimaryFocus, isTrue);
      await _close(tester);
    });
  });

  for (final textSize in [1.0, 2.0]) {
    testWidgets('an answer is read out under the title, text ×$textSize',
        (tester) async {
      final handle = tester.ensureSemantics();
      final app = await _open(tester, (nav) => nav.open(AppPage.ask),
          size: const Size(390, 6000), textSize: textSize);
      await app.ask.ask('What should I eat right now?');
      // The answer fades in part by part.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      String titles(int level) => [
            for (final node in _nodes(tester))
              if (node.getSemanticsData().headingLevel == level) node.label,
          ].join();
      expect(titles(1), 'Ask BargainByte');
      expect(titles(2), 'What should I eat right now?');
      expect([
        for (final node in _nodes(tester))
          if (node.getSemanticsData().hasFlag(SemanticsFlag.isLiveRegion))
            node.label,
      ], [
        app.ask.turns.single.answer!.text
      ]);
      expect(_cutTexts(tester), isEmpty);
      await _close(tester);
      handle.dispose();
    });
  }

  testWidgets('a link to another site says that it opens a new tab',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
        home: Material(child: OutsideLink('Menu', 'https://example.com'))));
    expect(tester.getSemantics(find.byType(OutsideLink)),
        containsSemantics(label: 'Menu\nopens in a new tab', isButton: true));
    handle.dispose();
  });

  group('what is side by side is read one after the other:', () {
    Future<List<String>> read(
        WidgetTester tester, void Function(AppNav nav) open) async {
      final handle = tester.ensureSemantics();
      await _open(tester, open, size: const Size(1280, 4000));
      final labels = [
        for (final node in _nodes(tester))
          if ('${node.label}${node.tooltip}' case final text
              when text.isNotEmpty)
            text,
      ];
      await _close(tester);
      handle.dispose();
      return labels;
    }

    testWidgets('the ingredients, then the steps', (tester) async {
      final recipe = SampleRecipes.byId(_recipe)!;
      final labels = await read(tester, (nav) => nav.openRecipe(_recipe));
      final start = labels.indexOf('Ingredients');
      final steps = labels.indexOf('Steps');
      for (final item in recipe.ingredients) {
        expect(labels.indexOf(item), inExclusiveRange(start, steps));
      }
      expect(labels.skip(steps + 1).take(recipe.steps.length), [
        for (final (i, step) in recipe.steps.indexed) '${i + 1}\n$step',
      ]);
    });

    testWidgets('each card on Savings', (tester) async {
      final labels = await read(tester, (nav) => nav.open(AppPage.savings));
      expect(labels[labels.indexOf('Saved so far') + 1], r'$0.00');
      expect(labels[labels.indexOf('Left to spend this week') + 1], r'$60.00');
    });

    testWidgets('each recipe, then its save button', (tester) async {
      final labels = await read(tester, (nav) => nav.open(AppPage.recipes));
      final saves = [
        for (final (i, label) in labels.indexed)
          if (label.startsWith('Save ')) i,
      ];
      expect(saves, isNotEmpty);
      for (final i in saves) {
        final name = labels[i].substring('Save '.length);
        expect(labels[i - 1], startsWith('$name\n'));
      }
    });
  });

  group('a window of 320 pixels needs no sideways scrolling:', () {
    for (final MapEntry(key: name, value: open) in _pages.entries) {
      testWidgets(name, (tester) async {
        await _open(tester, open, size: const Size(320, 6000));
        expect(_cutTexts(tester), isEmpty);
        await _close(tester);
      });
    }
  });
}
