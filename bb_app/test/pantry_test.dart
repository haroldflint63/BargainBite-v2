import 'dart:convert';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/food_names.dart';
import 'package:bb_app/v2/screens/recipes/add_food_panel.dart';
import 'package:bb_app/v2/services/pantry_service.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

PantryService _service({Object? photo, http.Response? product}) =>
    PantryService(
      ai: AiProxyClient(
        baseUrl: 'https://app.test/api/ai',
        client: MockClient((_) async => photo == null
            ? http.Response('', 400)
            : http.Response(
                jsonEncode({
                  'choices': [
                    {
                      'message': {'content': jsonEncode(photo)}
                    }
                  ],
                }),
                200)),
      ),
      client: MockClient((_) async => product ?? http.Response('', 500)),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('matches product names to ingredients', () {
    for (final (text, id) in [
      ("Bush's Black Beans 15 oz", 'black_beans'),
      ('Large Eggs 12 ct', 'egg'),
      ('EGGS LARGE 12CT', 'egg'),
      ('WHOLE MILK GAL', 'milk'),
      ('Old fashioned oats', 'oats'),
      ('Cheddar cheese', 'cheddar'),
      ('lemon juice', 'lemon_juice'),
      ('tomatoes', 'tomato'),
      ('soy milk', 'soy_milk'),
      ('egg noodles', null),
      ('almond milk', null),
      ('apple pie', null),
      ('Dish soap', null),
      ('', null),
    ]) {
      final food = foodNamed(text);
      expect(food?.id, id, reason: text);
    }
  });

  test('a barcode needs a correct check digit', () {
    expect(PantryService.isBarcode('3017620422003'), isTrue);
    expect(PantryService.isBarcode('036000291452'), isTrue);
    expect(PantryService.isBarcode('3017620422004'), isFalse);
    expect(PantryService.isBarcode('12345'), isFalse);
  });

  test('photo results are cleaned, not trusted', () {
    expect(
        PantryService.parse({
          'items': ['Eggs', 'eggs', '<b>x</b>', 7, 'a' * 60, 'black beans'],
        }),
        ['eggs', 'black beans']);
    expect(PantryService.parse('nope'), isEmpty);
  });

  test('an unlisted product is null and an outage throws', () async {
    expect(
        await _service(product: http.Response('{}', 404)).lookUp('1'), isNull);
    expect(_service().lookUp('1'), throwsException);
  });

  testWidgets('saves only what the student keeps', (tester) async {
    final state = BBAppState();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        theme: BBTheme.light(),
        home: Scaffold(
          body: AddFoodPanel(
            service: _service(photo: {
              'items': ['eggs', 'black beans'],
            }),
            pickImage: () async => XFile.fromData(base64Decode('/9j/4AAQ')),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Choose a photo'));
    await tester.pumpAndSettle();
    expect(find.text('eggs'), findsOneWidget);
    expect(state.pantry, isEmpty);

    await tester.tap(find.text('eggs'));
    await tester.pump();
    await tester.ensureVisible(find.text('Add 1 to my pantry'));
    await tester.tap(find.text('Add 1 to my pantry'));
    await tester.pump();
    expect(state.pantry.single.foodId, 'black_beans');
    expect(state.pantry.single.source, 'photo');
  });
}
