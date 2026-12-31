// What is saved, where, for how long, and what deleting it does.
import 'dart:convert';
import 'dart:io';

import 'package:bb_app/v2/agent/agent_tools.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/local_store.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/screens/profile_screen.dart';
import 'package:bb_app/v2/services/supabase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_page.dart';

/// Keeps rows in memory, and can lose its connection.
class _Server extends Fake implements SupabaseService {
  final rows = <String, Map<String, dynamic>>{};
  bool online = true;
  int writes = 0;

  @override
  String? currentUserId;

  @override
  bool get isReady => true;

  @override
  Future<bool> ensureSignedIn() async {
    if (online) currentUserId ??= 'anonymous';
    return currentUserId != null;
  }

  @override
  Future<List<Map<String, dynamic>>?> fetchClasses() async =>
      online && currentUserId != null ? [...rows.values] : null;

  @override
  Future<bool> upsertClasses(List<Map<String, dynamic>> classes) async {
    if (!online) return false;
    writes++;
    for (final row in classes) {
      rows['${row['id']}'] = {...row, 'user_id': currentUserId};
    }
    return true;
  }

  @override
  Future<bool> deleteClasses(List<String> ids) async {
    if (!online) return false;
    writes++;
    ids.forEach(rows.remove);
    return true;
  }

  @override
  Future<bool> deleteAccount() async {
    if (!online) return false;
    rows.clear();
    currentUserId = null;
    return true;
  }
}

ClassBlock _class(String id, {int day = 0, int start = 600}) => ClassBlock(
      id: id,
      label: id.toUpperCase(),
      day: day,
      start: start,
      end: start + 75,
      location: CampusBuilding.usu,
      firstDay: DateTime(2026, 8, 24),
    );

final _now = DateTime(2026, 9, 16, 12);

void main() {
  late _Server server;
  late LocalStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    server = _Server();
    store = LocalStore(await SharedPreferences.getInstance());
  });

  /// Opens the app, as a new visit in the same browser would.
  Future<BBAppState> open({bool wait = true}) async {
    final state = BBAppState(
      forecast: FixedForecast(),
      store: store,
      supabase: server,
      clock: () => _now,
    );
    if (wait) await pumpEventQueue();
    return state;
  }

  test('no tool gives the assistant the name of the student', () async {
    final state = await open()
      ..setName('Xiomara');
    final tools = AgentTools(state);
    addTearDown(tools.dispose);
    final asked = <String, Map<String, dynamic>>{
      for (final name in tools.names)
        if (!name.startsWith('propose_')) name: {},
      'get_recipe': {'name': 'Microwave Mug Eggs'},
      'get_walking_route': {'from': 'library', 'to': 'Panda'},
      'plan_groceries': {'budget_usd': 30},
      'search_recipes': {'query': 'soup'},
    };
    for (final MapEntry(key: tool, value: args) in asked.entries) {
      final answer = jsonEncode((await tools.run(tool, args)).data);
      expect(answer, isNot(contains('"error"')), reason: tool);
      expect(answer, isNot(contains('Xiomara')), reason: tool);
    }
  });

  group('The copy of the schedule on the server', () {
    test('has the columns that the database tests write', () {
      // db_test/schema.test.mjs saves this row in the real schema.
      final row =
          jsonDecode(File('test/fixtures/class_row.json').readAsStringSync())
              as Map;
      final saved = BBAppState.classFromRow({...row});
      expect(BBAppState.classToRow(saved!), row);
    });

    test('a visitor without classes gets no account', () async {
      final state = await open();
      expect(state.exampleSchedule, isTrue);
      state.toggleFavorite('oats');
      await pumpEventQueue();
      expect(server.currentUserId, isNull);
      expect(server.rows, isEmpty);
    });

    test('a class added offline is kept and sent at the next start', () async {
      final first = await open()
        ..clearClasses()
        ..addClass(_class('old'));
      await pumpEventQueue();
      expect(server.rows.keys, ['old']);

      server.online = false;
      first
        ..addClass(_class('new', day: 2))
        ..removeClasses([first.classes.first]);
      await pumpEventQueue();
      expect(server.rows.keys, ['old'], reason: 'the server heard nothing');

      server.online = true;
      final second = await open();
      expect(second.classes.map((c) => c.id), ['new']);
      expect(server.rows.keys, ['new']);
    });

    test('nothing is sent when nothing changed', () async {
      await open()
        ..clearClasses()
        ..addClass(_class('a'));
      await pumpEventQueue();
      final before = server.writes;
      await open();
      expect(server.writes, before);
    });

    test('changes made while one is being sent are not lost', () async {
      final state = await open()
        ..clearClasses();
      for (var i = 0; i < 5; i++) {
        state.addClass(_class('c$i', start: 480 + i * 90));
      }
      state.removeClasses([state.classes[1]]);
      await pumpEventQueue();
      expect(server.rows.keys, unorderedEquals(['c0', 'c2', 'c3', 'c4']));
    });

    test('undoing the first change removes it from the server', () async {
      final state = await open()
        ..addClass(_class('mine'));
      await pumpEventQueue();
      expect(server.rows, contains('mine'));
      state.undoClasses();
      await pumpEventQueue();
      expect(state.exampleSchedule, isTrue);
      expect(server.rows, isEmpty, reason: 'the example is not saved');
    });

    test('a device without a schedule reads the one on the server', () async {
      server
        ..currentUserId = 'anonymous'
        ..rows['saved'] = BBAppState.classToRow(_class('saved'));
      final state = await open();
      expect(state.classes.map((c) => c.id), ['saved']);
      expect(state.exampleSchedule, isFalse);
    });

    test('a database without the new columns is not written every time', () {
      final row = BBAppState.classToRow(_class('a'));
      final old = {...row}
        ..remove('start_minute')
        ..remove('title');
      expect(BBAppState.classChanges(here: [row], there: [old]).send, isEmpty);
      final (:send, :remove) = BBAppState.classChanges(here: [
        {...row, 'day': 3}
      ], there: [
        old,
        {'id': 'gone'}
      ]);
      expect(send.single['day'], 3);
      expect(remove, ['gone']);
    });
  });

  MealLog meal(int daysAgo) => MealLog(
        id: '$daysAgo',
        name: 'Soup',
        cents: 400,
        at: _now.subtract(Duration(days: daysAgo)),
      );

  test('old meals and receipts are deleted when they reach the limit',
      () async {
    final state = await open()
      ..logMeal(meal(1))
      ..logMeal(meal(200))
      ..addReceipt(GroceryReceipt(
          id: 'r',
          store: 'Market',
          cents: 900,
          at: _now.subtract(const Duration(days: 91))));
    expect(state.olderThan(365), 0);
    expect(state.olderThan(90), 2);
    state.setKeepDays(90);
    expect(state.mealLogs.map((m) => m.id), ['1']);
    expect(state.receipts, isEmpty);

    // Read back on a later day, the last one is too old as well.
    final later = BBAppState(
      forecast: FixedForecast(),
      store: store,
      supabase: server,
      clock: () => _now.add(const Duration(days: 90)),
    );
    expect(later.keepDays, 90);
    expect(later.mealLogs, isEmpty);
  });

  testWidgets('shortening the history asks first', (tester) async {
    final state = BBAppState(
        forecast: FixedForecast(), supabase: server, clock: () => _now)
      ..logMeal(meal(1))
      ..logMeal(meal(200));
    await TestPage(state: state).pump(tester, const ProfileScreen());

    Future<void> choose(String label) async {
      final field = find.byType(DropdownButtonFormField<int?>);
      await tester.ensureVisible(field);
      await tester.pump();
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await choose('90 days');
    expect(find.text('Delete 1 older entry?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(state.mealLogs, hasLength(2));
    expect(state.keepDays, isNull);
    expect(find.text('Until I delete them'), findsOneWidget);

    await choose('90 days');
    await tester.tap(find.text('Delete 1 older entry'));
    await tester.pumpAndSettle();
    expect(state.mealLogs, hasLength(1));
    expect(find.text('90 days'), findsOneWidget);
  });

  testWidgets('deleting everything empties the device and the server',
      (tester) async {
    final state = BBAppState(
        forecast: FixedForecast(),
        store: store,
        supabase: server,
        clock: () => _now)
      ..setName('Sam')
      ..logMeal(meal(1))
      ..addClass(_class('mine'));
    await tester.pump();
    expect(server.rows, isNotEmpty);
    await TestPage(state: state).pump(tester, const ProfileScreen());

    Future<void> delete() async {
      await tester.ensureVisible(find.text('Delete my data'));
      await tester.pump();
      await tester.tap(find.text('Delete my data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete everything'));
      await tester.pumpAndSettle();
    }

    server.online = false;
    await delete();
    expect(find.textContaining('The server did not respond'), findsOneWidget);
    expect(state.name, isEmpty);
    expect(state.mealLogs, isEmpty);
    expect(state.exampleSchedule, isTrue);
    expect(server.rows, isNotEmpty);

    // The next visit finishes the job instead of bringing the classes back.
    server.online = true;
    final next = await open(wait: false);
    await tester.pump(const Duration(seconds: 5));
    expect(server.rows, isEmpty);
    expect(server.currentUserId, isNull);
    expect(next.exampleSchedule, isTrue);
    expect(store.load(), isNot(contains('delete_account')));

    await delete();
    expect(find.text('Your data was deleted.'), findsOneWidget);
    expect(store.load(), isEmpty);
  });
}
