import 'dart:convert';
import 'dart:io';

import 'package:bb_app/main.dart';
import 'package:bb_app/v2/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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
          '${rule['source']}'.substring(1),
    };
    expect(served, {
      for (final page in AppPage.values)
        if (page != AppPage.home) page.path,
    });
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
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });
}
