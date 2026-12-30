import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/usage.dart';
import 'package:bb_app/v2/demo/demo_script.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/satellite/imaging_passes.dart';
import 'package:bb_app/v2/satellite/orbit.dart';
import 'package:bb_app/v2/screens/demo_screen.dart';
import 'package:bb_app/v2/screens/engineering_screen.dart';
import 'package:bb_app/v2/screens/satellite_lab_screen.dart';
import 'package:bb_app/v2/services/open_data.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

Future<void> _pump(WidgetTester tester, Widget screen, {double width = 390}) {
  tester.view
    ..physicalSize = Size(width, 8000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => BBAppState()),
      ChangeNotifierProvider(create: (_) => AppNav()),
    ],
    child: MaterialApp(theme: BBTheme.light(), home: screen),
  ));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('every demo step runs offline and gives the same result twice',
      (tester) async {
    Future<List<String>> run() async {
      final script = DemoScript(BBAppState());
      final seen = <String>[];
      for (final step in script.steps) {
        final result = await step.run();
        expect(result.lines, isNotEmpty, reason: step.title);
        seen.add('${step.title}: ${result.lines}');
      }
      script.dispose();
      return seen;
    }

    final first = (await tester.runAsync(run))!;
    expect(first, hasLength(14));
    expect(await tester.runAsync(run), first);
    expect(first.join(), isNot(contains('null')));
    expect(
        first[1],
        allOf(contains('(Classes before confirming, 0)'),
            contains('(Classes after confirming, 1)')));
    expect(first[8], contains('(Rejected drafts, 1)'));
  });

  testWidgets('the demo leaves the visitor\'s own data alone', (tester) async {
    // Loaded first, because files load in real time and widgets do not.
    await tester.runAsync(() async {
      final script = DemoScript(BBAppState());
      for (final step in script.steps.take(4)) {
        await step.run();
      }
      script.dispose();
    });
    await _pump(tester, const DemoScreen());
    final state = tester.element(find.byType(DemoScreen)).read<BBAppState>();
    final before = jsonEncode(state.toJson());
    await tester.tap(find.text('Step through it myself'));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    expect(find.text('Step 4 of 14'), findsOneWidget);
    expect(jsonEncode(state.toJson()), before);
  });

  for (final width in [390.0, 1200.0]) {
    testWidgets('results load from the saved files, $width wide',
        (tester) async {
      await _pump(
        tester,
        EngineeringScreen(read: (path) async => File(path).readAsStringSync()),
        width: width,
      );
      await tester.pump();
      expect(find.text('Meal ranking'), findsOneWidget);
      expect(find.text('Meaning (in the app)'), findsOneWidget);
    });
  }

  testWidgets('results show what this device measured, and can clear it',
      (tester) async {
    await _pump(
      tester,
      EngineeringScreen(read: (path) async => File(path).readAsStringSync()),
    );
    await tester.pump();
    expect(find.text('On this device'), findsNothing);

    final state =
        tester.element(find.byType(EngineeringScreen)).read<BBAppState>()
          ..addTime(UsageTime.answer, const Duration(milliseconds: 900))
          ..addTime(UsageTime.answer, const Duration(milliseconds: 1500))
          ..addTime(UsageTime.answer, const Duration(milliseconds: 1400))
          ..addTime(UsageTime.answer, const Duration(hours: 1))
          ..toggleFavorite('oats');
    await tester.pump();
    expect(find.text('1.4 s'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'an hour is not an answer');
    expect(find.text('Recipes saved'), findsOneWidget);

    final again = Usage()..restore(jsonDecode(jsonEncode(state.usage)));
    expect(again.toJson(), state.usage.toJson());

    await tester.tap(find.text('Clear these numbers'));
    await tester.pump();
    expect(find.text('On this device'), findsNothing);
  });

  group('satellite lab', () {
    Map<ImagingSatellite, Orbit> orbits(Duration age) {
      final rows =
          jsonDecode(File('assets/campus/orbits.json').readAsStringSync())
              as List;
      final epoch = DateTime.now().toUtc().subtract(age).toIso8601String();
      return {
        for (final (i, row) in rows.cast<Map<String, dynamic>>().indexed)
          ImagingSatellite.all[i]: Orbit.fromJson(
              {...row, 'EPOCH': epoch.substring(0, epoch.length - 1)})!,
      };
    }

    Future<void> open(WidgetTester tester, Duration age,
        {double width = 390}) async {
      await _pump(
        tester,
        SatelliteLabScreen(
          orbits: Stream.value(orbits(age)),
          countOverhead: () async => (above: 12, listed: 451),
          measure: () async => 84,
        ),
        width: width,
      );
      await tester.pump();
      addTearDown(() => tester.pumpWidget(const SizedBox()));
    }

    for (final width in [390.0, 1200.0]) {
      testWidgets('lists passes, $width wide', (tester) async {
        await open(tester, const Duration(hours: 5), width: width);
        expect(find.textContaining('measured 5 hours ago'), findsOneWidget);
        expect(find.textContaining('km from campus'), findsWidgets);
      });
    }

    testWidgets('does not predict passes from old orbits', (tester) async {
      await open(tester, const Duration(days: 60));
      expect(find.textContaining('measured 60 days ago'), findsOneWidget);
      expect(find.textContaining('km from campus'), findsNothing);
      expect(find.textContaining('too old to predict'), findsOneWidget);
    });

    testWidgets('never presents a satellite overhead as service',
        (tester) async {
      await open(tester, const Duration(hours: 5));
      expect(find.text('Unknown'), findsNothing);
      await tester.tap(find.text('Check now'));
      await tester.pump();
      expect(find.text('12'), findsOneWidget);
      expect(find.text('84 ms'), findsOneWidget);
      expect(find.text('Unknown'), findsOneWidget);
    });

    testWidgets('shows the saved orbits first, and only then newer ones',
        (tester) async {
      Future<List<Map<ImagingSatellite, Orbit>>> load(http.Client client) =>
          loadOrbits(OpenData(client: client)).toList();
      await tester.runAsync(() async {
        final offline = await load(
            MockClient((_) async => http.Response('Service Unavailable', 404)));
        expect(offline.single.keys, ImagingSatellite.all);

        final saved =
            jsonDecode(File('assets/campus/orbits.json').readAsStringSync())
                as List;
        final updated = await load(MockClient((request) async => http.Response(
            jsonEncode([
              for (final row in saved.cast<Map<String, dynamic>>())
                if ('${row['NORAD_CAT_ID']}' ==
                    request.url.queryParameters['CATNR'])
                  {...row, 'EPOCH': '2030-01-01T00:00:00.000000'},
            ]),
            200)));
        expect(updated, hasLength(2));
        expect(
            updated.last.values.map((o) => o.epoch.year), everyElement(2030));
      });
    });
  });
}
