// How the app starts, and what is left when a part of it breaks.
import 'package:bb_app/config/app_config.dart';
import 'package:bb_app/main.dart';
import 'package:bb_app/v2/widgets/broken_part.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_page.dart';

void main() {
  test('nothing outside is used unless the build says so', () {
    expect(AppConfig.hasAiProxy, isFalse);
    expect(AppConfig.hasSupabase, isFalse);
    expect(AppConfig.campusApiUrl, isEmpty);
  });

  testWidgets('the app starts in a browser that stores nothing',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Ask AI'), findsWidgets);
    expect(find.text('BargainByte'), findsWidgets);
    await TestPage.close(tester);
  });

  testWidgets('a part that breaks says so, and the rest stays', (tester) async {
    final before = ErrorWidget.builder;
    ErrorWidget.builder = BrokenPart.instead;
    await tester.pumpWidget(MaterialApp(
      home: Column(children: [
        const Text('The rest of the page'),
        Builder(builder: (_) => throw StateError('broken')),
      ]),
    ));
    ErrorWidget.builder = before;
    expect(tester.takeException(), isStateError);
    expect(
        find.textContaining('This part could not be shown.'), findsOneWidget);
    expect(find.text('The rest of the page'), findsOneWidget);
  });
}
