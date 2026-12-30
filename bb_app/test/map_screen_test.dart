import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/campus/campus_map.dart';
import 'package:bb_app/v2/router.dart';
import 'package:bb_app/v2/screens/map/place_list.dart';
import 'package:bb_app/v2/screens/map_screen.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Future<BBAppState> _pump(WidgetTester tester,
    {Size? size, String? venue}) async {
  await tester.runAsync(CampusMap.load);
  tester.view.physicalSize = size ?? const Size(1280, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final state = BBAppState(clock: () => DateTime(2026, 9, 14, 13));
  final nav = AppNav()..open(AppPage.map, venue: venue);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: state),
      ChangeNotifierProvider<AppNav?>.value(value: nav),
    ],
    child: MaterialApp(
        theme: BBTheme.light(), home: const MapScreen(showMap: false)),
  ));
  // The campus file loads in real time, not in the test's own clock.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
  return state;
}

void main() {
  testWidgets('choosing a place shows a route, and each choice explains itself',
      (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'pueblo');
    await tester.pump();
    await tester.tap(find.text('Pueblo'));
    await tester.pumpAndSettle();
    expect(find.text('Walk from University Library'), findsOneWidget);
    expect(find.textContaining('in shade (estimate)'), findsOneWidget);

    await tester.tap(find.text('Avoid steps'));
    await tester.pumpAndSettle();
    expect(find.textContaining('check before relying on it'), findsOneWidget);

    await tester.tap(find.text('All places'));
    await tester.pumpAndSettle();
    expect(find.text('Places to eat'), findsOneWidget);
  });

  testWidgets('filters that match nothing offer a way back', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    await tester.tap(find.text('Clear search and filters'));
    await tester.pump();
    expect(find.byType(PlaceCard), findsWidgets);
  });

  testWidgets('other pages can open the map at a place, also on a phone',
      (tester) async {
    await _pump(tester, size: const Size(390, 844), venue: 'pueblo');
    expect(find.text('Pueblo'), findsOneWidget);
  });
}
