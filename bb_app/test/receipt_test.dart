import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/screens/savings/receipt_screen.dart';
import 'package:bb_app/v2/services/receipt_service.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

const _groceries = '''
TRADER JOE'S
14 Main St, 555 123 4567
2x BLACK BEANS 2.58 F
LARGE EGGS 12 CT\t3.49 F
CASHEWS 5.99
PAPER TOWELS \$6.49 T
SUBTOTAL 18.55
TAX 0.62
TOTAL SAVINGS 1.00
TOTAL 19.17
VISA 19.17
''';

/// Answers the two calls that reading a receipt makes.
ReceiptService _service(String text, {String? sorted, int status = 200}) =>
    ReceiptService(
      proxyUrl: 'https://app.test/api/ai',
      client: MockClient((request) async {
        if (request.url.path.endsWith('/ocr')) {
          return http.Response(
              jsonEncode({
                'ParsedResults': [
                  {'ParsedText': text}
                ]
              }),
              status);
        }
        if (sorted == null) return http.Response('', 400);
        return http.Response(
            jsonEncode({
              'message': {
                'content': [
                  {'text': sorted}
                ]
              }
            }),
            200);
      }),
    );

void main() {
  test('reads lines, the store and the total', () {
    final receipt = ScannedReceipt.parse(_groceries);
    expect(receipt.store, "Trader Joe's");
    expect(receipt.printedTotal, 1917);
    expect([
      for (final line in receipt.lines) (line.name, line.quantity, line.cents)
    ], [
      ('Black beans', 2, 258),
      ('Large eggs 12 ct', 1, 349),
      ('Cashews', 1, 599),
      ('Paper towels', 1, 649),
    ]);
    // Nothing is counted twice.
    expect(receipt.linesCents, 1855);
    expect(receipt.addsUp, isTrue);
  });

  test('puts prices back on their rows when the photo was tilted', () {
    // What OCR.space returned for a receipt tilted by about one degree.
    final receipt = ScannedReceipt.parse('SAMPLE GROCERY\t\n123 TEST ST\t\n'
        'BANANAS\t\n1.29\t\nWHOLE MILK GAL\t3.49\t\n'
        'BLACK BEANS 2 @ 0.99\t1.98\t\nEGGS LARGE 12CT\t4.29\t\n'
        'SUBTOTAL\t\n11.05\t\nTAX\t\n0.52\t\nTOTAL\t\n11.57\t\n'
        'VISA\t\n11.57\t\nCHANGE\t\n0.00\t');
    expect([
      for (final line in receipt.lines) (line.name, line.quantity, line.cents)
    ], [
      ('Bananas', 1, 129),
      ('Whole milk gal', 1, 349),
      ('Black beans', 2, 198),
      ('Eggs large 12ct', 1, 429),
    ]);
    expect((receipt.printedTotal, receipt.addsUp), (1157, true));
  });

  test('does not guess when names and prices were read apart', () {
    final receipt = ScannedReceipt.parse(
        'BURRITO\nICED TEA\nSUBTOTAL\nTOTAL\n9.75\n2.95\n12.70\n13.91');
    expect(receipt.lines, isEmpty);
    expect(receipt.printedTotal, isNull);
  });

  test('notices a missing line', () {
    final receipt =
        ScannedReceipt.parse('Latte 4.00\nSubtotal 7.25\nTotal 7.94');
    expect(receipt.addsUp, isFalse);
  });

  test('adds the lines up when no total is printed', () {
    final receipt = ScannedReceipt.parse('Latte 4.00\nBagel 3.25');
    expect((receipt.printedTotal, receipt.linesCents), (null, 725));
    expect(ScannedReceipt.parse('TIP 2.00\nThank you!').lines, isEmpty);
  });

  test('a model writes out names and sorts lines, within limits', () async {
    final receipt = await _service(
            'CHKN BRST 6.00\nLATTE 4.00\nBAGEL 3.25\nSOAP 2.00',
            sorted: '{"items":['
                '{"index":1,"name":"Chicken breast","category":"Meat and fish"},'
                '{"index":2,"name":"Latte, save \$3","category":"Drinks"},'
                '{"index":3,"name":"Bagel","category":"Made up"}]}')
        .read(Uint8List(4));
    expect([
      for (final line in receipt!.lines) (line.name, line.category, line.cents)
    ], [
      ('Chicken breast', 'Meat and fish', 600),
      // A name with a price in it is not used.
      ('Latte', 'Drinks', 400),
      // Rules sort what the model got wrong or left out.
      ('Bagel', 'Meals', 325),
      ('Soap', 'Household', 200),
    ]);
    expect(receipt.lines.first.printed, 'CHKN BRST');
  });

  test('the server asks the model for the categories the app knows', () {
    final server = File('../api/_text.mjs').readAsStringSync();
    final list = RegExp(r'receiptCategories = \[([^\]]*)\]').firstMatch(server);
    expect(RegExp("'([^']+)'").allMatches(list![1]!).map((m) => m[1]),
        ReceiptService.categories);
  });

  test('rules sort the lines when the model does not answer', () async {
    for (final sorted in [null, 'not json', '{"items":[]}']) {
      final receipt =
          await _service(_groceries, sorted: sorted).read(Uint8List(4));
      expect([for (final line in receipt!.lines) line.category],
          ['Groceries', 'Groceries', 'Other', 'Household']);
    }
    expect(ReceiptService.categoryOf('Bean burrito'), 'Meals');
    expect(ReceiptService.categoryOf('Iced tea'), 'Drinks');
    expect(ReceiptService.categoryOf('Steak'), 'Other');
  });

  test('gives up when the picture is refused', () async {
    expect(await _service('', status: 403).read(Uint8List(4)), isNull);
  });

  late AppNav nav;

  Future<BBAppState> review(WidgetTester tester, String text) async {
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = BBAppState(clock: () => DateTime(2026, 9, 15, 12));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: state),
        ChangeNotifierProvider(create: (_) => nav = AppNav()),
      ],
      child: MaterialApp(
        theme: BBTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ReceiptScreen(
                    service: _service(text),
                    pickImage: (_) async => XFile.fromData(Uint8List(4)),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a photo'));
    // The model refuses in these tests, so the rules sort the lines.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    return state;
  }

  testWidgets('groceries go to the pantry only after the student saves',
      (tester) async {
    final state = await review(tester, _groceries);
    expect(find.text('Check what was read'), findsOneWidget);
    expect(state.pantry, isEmpty);
    expect(state.receipts, isEmpty);

    // Without the eggs.
    await tester.tap(find.text('Large eggs 12 ct'));
    await tester.pump();
    await tester.tap(find.text('Save groceries'));
    await tester.pumpAndSettle();
    expect(state.receipts.single.store, "Trader Joe's");
    expect(state.receipts.single.cents, 1917);
    expect([for (final item in state.pantry) item.foodId], ['black_beans']);
    expect(state.mealLogs, isEmpty);

    await tester.tap(find.text('See recipes'));
    expect((nav.page, nav.section), (AppPage.recipes, RecipeSection.pantry));
  });

  testWidgets('a restaurant receipt becomes a meal', (tester) async {
    final state = await review(tester, 'El Nopal\nTaco plate 8.50\nTotal 9.31');
    await tester.tap(find.text('Save meal'));
    await tester.pumpAndSettle();
    final meal = state.mealLogs.single;
    expect(
        (meal.name, meal.place, meal.cents), ('Taco plate', 'El Nopal', 931));
    expect(state.receipts, isEmpty);
    expect(find.text('Meal saved.'), findsOneWidget);
    expect(find.text('See recipes'), findsNothing);
  });

  testWidgets('says so when no prices were read', (tester) async {
    await review(tester, 'blurry');
    expect(find.textContaining('No prices could be read'), findsOneWidget);
    expect(find.text('Save groceries'), findsNothing);
  });
}
