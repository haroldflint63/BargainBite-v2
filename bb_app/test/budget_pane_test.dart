import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/screens/recipes/budget_pane.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> plan(WidgetTester tester, String budget) async {
    await tester.enterText(find.byType(TextField), budget);
    await tester.tap(find.text('Make a plan'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final width in [390.0, 1200.0]) {
    testWidgets('plans within the budget or says why not, $width wide',
        (tester) async {
      tester.view
        ..physicalSize = Size(width, 4000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => BBAppState(),
        child: MaterialApp(
          theme: BBTheme.light(),
          home:
              const Scaffold(body: SingleChildScrollView(child: BudgetPane())),
        ),
      ));

      await plan(tester, 'lots');
      expect(find.textContaining('Enter a budget'), findsOneWidget);

      await plan(tester, '5');
      expect(find.text('No plan meets every limit'), findsOneWidget);
      expect(find.text('Grocery list'), findsNothing);
      await tester.tap(find.textContaining('See the'));
      await tester.pump();
      expect(find.text('Grocery list'), findsOneWidget);

      await plan(tester, '60');
      expect(find.textContaining('15 meals for'), findsOneWidget);
      expect(find.text('Day 5'), findsOneWidget);
    });
  }
}
