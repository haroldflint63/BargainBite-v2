import 'dart:convert';

import 'package:bb_app/services/ai_proxy_client.dart';
import 'package:bb_app/v2/agent/agent_tools.dart';
import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/data/csun_data.dart';
import 'package:bb_app/v2/data/local_store.dart';
import 'package:bb_app/v2/data/models.dart';
import 'package:bb_app/v2/data/student_data.dart';
import 'package:bb_app/v2/planner/calendar_export.dart';
import 'package:bb_app/v2/screens/map/venue_pins.dart';
import 'package:bb_app/v2/screens/meal_plan/import_schedule_sheet.dart';
import 'package:bb_app/v2/services/forecast_service.dart';
import 'package:bb_app/v2/services/photo.dart';
import 'package:bb_app/v2/services/schedule_import_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart' show Epsg3857;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pictures.dart';

Map<String, Object?> _row(String label, List<String> days, String start,
        String end, String? building) =>
    {
      'label': label,
      'days': days,
      'start': start,
      'end': end,
      'building': building,
    };

String _forecastJson() => jsonEncode({
      'current': {'temperature_2m': 58.4, 'weather_code': 61, 'is_day': 1},
      'hourly': {
        'temperature_2m': List.filled(24, 60.2),
        'precipitation_probability': [
          for (var h = 0; h < 24; h++) h == 15 ? 80 : (h == 3 ? null : 10),
        ],
      },
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('saved settings', () {
    test('survive a restart', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(await SharedPreferences.getInstance());
      final first = BBAppState(store: store)
        ..setGoal(MealGoal.cheapest)
        ..setDiningBalance(120)
        ..toggleDarkMode()
        ..setTextSize(1.5);
      first.removeClasses([first.classes.firstWhere((c) => c.id == 'c1')]);

      final restarted = BBAppState(store: store);
      expect(restarted.goal, MealGoal.cheapest);
      expect(restarted.diningBalance, 120);
      expect(restarted.darkMode, isTrue);
      expect(restarted.textSize, 1.5);
      expect(restarted.classes.map((c) => c.id), isNot(contains('c1')));
      expect(restarted.classes, hasLength(5));
    });

    test('are saved by their own change, not by the next one', () async {
      final changes = <String, void Function(BBAppState)>{
        'name': (s) => s.setName('Sam'),
        'home': (s) => s.setHome(CampusBuilding.sierraHall),
        'goal': (s) => s.setGoal(MealGoal.cheapest),
        'dark': (s) => s.toggleDarkMode(),
        'text_size': (s) => s.setTextSize(1.5),
        'prefer_dorm': (s) => s.setPreferDormCooking(!s.preferDormCooking),
        'dining_balance': (s) => s.setDiningBalance(120),
        'weekly_budget': (s) => s.setWeeklyBudget(45),
        'equipment': (s) => s.setRules(equipment: {}),
        'diet': (s) => s.setRules(diet: Diet.vegan),
        'avoid': (s) => s.setRules(avoid: {Allergen.milk}),
        'favorites': (s) => s.toggleFavorite('r_mug_eggs'),
        'keep_days': (s) => s.setKeepDays(30),
      };
      for (final MapEntry(key: name, value: change) in changes.entries) {
        SharedPreferences.setMockInitialValues({});
        final store = LocalStore(await SharedPreferences.getInstance());
        final state = BBAppState(store: store);
        final before = state.toJson()[name];
        change(state);
        final after = state.toJson()[name];
        expect(after, isNot(before), reason: name);
        expect(BBAppState(store: store).toJson()[name], after, reason: name);
      }
    });

    test('built-in deals show before the network answers', () {
      final state = BBAppState()..primeLoad();
      expect(state.visibleDeals, isNotEmpty);
    });

    test('damaged data falls back to defaults', () async {
      for (final saved in ['{', '[]', '{"goal":7,"classes":[1,{}]}']) {
        SharedPreferences.setMockInitialValues({'bargainbyte.v1': saved});
        final store = LocalStore(await SharedPreferences.getInstance());
        expect(BBAppState(store: store).goal, MealGoal.balanced);
      }
    });
  });

  group('forecast', () {
    test('reads Open-Meteo and finds the next rain', () async {
      final service = ForecastService(
          client: MockClient((_) async => http.Response(_forecastJson(), 200)));
      final forecast = (await service.today())!;
      expect(forecast.temperature, 58);
      expect(forecast.condition, 'Rain');

      final state =
          BBAppState(forecast: service, clock: () => DateTime(2026, 9, 14, 20));
      final tools = AgentTools(state);
      expect((await tools.run('get_conditions', {})).data,
          containsPair('forecast', 'unavailable'));
      await state.refreshForecast();
      expect(
          (await tools.run('get_conditions', {})).data['hours'], hasLength(4));
      expect((await tools.run('get_conditions', {'hour': 15})).data['hours'], [
        allOf(containsPair('time', '3 PM'), containsPair('temperature_f', 60),
            containsPair('rain_chance_percent', 80)),
      ]);
    });

    test('is null when the service fails', () async {
      for (final response in [
        http.Response('', 500),
        http.Response('{}', 200),
      ]) {
        final service =
            ForecastService(client: MockClient((_) async => response));
        expect(await service.today(), isNull);
      }
    });
  });

  group('schedule import', () {
    test('splits days, keeps minutes and matches buildings', () {
      final found = ScheduleImportService.parse({
        'classes': [
          _row('COMP 380', ['Tue', 'Thu'], '14:00', '15:15',
              'Jacaranda Hall 1600'),
          _row('ART 124', ['Mon'], '09:30', '10:45', 'SQ104'),
          _row('MUS 1', ['Fri'], '08:00', '09:00', null),
        ],
      });
      expect([
        for (final f in found)
          '${f.block.label} ${f.block.day} ${f.block.start}-${f.block.end} '
              '${f.block.location.name} ${f.block.room} ${f.buildingKnown}',
      ], [
        'ART 124 0 570-645 sequoiaHall 104 true',
        'COMP 380 1 840-915 jacarandaHall 1600 true',
        'COMP 380 3 840-915 jacarandaHall 1600 true',
        'MUS 1 4 480-540 oviatt  false',
      ]);
      expect({for (final f in found) f.block.id}, hasLength(4));
    });

    test('drops entries that make no sense', () {
      expect(ScheduleImportService.parse('nope'), isEmpty);
      expect(ScheduleImportService.parse({'classes': 'x'}), isEmpty);
      expect(
        ScheduleImportService.parse({
          'classes': [
            7,
            {'label': 'No times'},
            _row('Backwards', ['Mon'], '15:00', '14:00', null),
            _row('Bad time', ['Mon'], '2pm', '99:00', null),
            _row('Bad day', ['Someday'], '10:00', '11:00', null),
            _row('  ', ['Mon'], '10:00', '11:00', null),
          ],
        }),
        isEmpty,
      );
    });

    testWidgets('the student reviews classes, and overlaps are blocked',
        (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final reply = {
        'choices': [
          {
            'message': {
              'content': jsonEncode({
                'classes': [
                  _row('COMP 380', ['Tue'], '14:00', '15:15', 'Jacaranda Hall'),
                  _row('HIST 1', ['Mon'], '10:00', '11:00', 'Sierra Tower'),
                ],
              }),
            },
          },
        ],
      };
      final service = ScheduleImportService(
        client: AiProxyClient(
          baseUrl: 'https://app.test/api/ai',
          client:
              MockClient((_) async => http.Response(jsonEncode(reply), 200)),
        ),
      );
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => BBAppState(),
        child: MaterialApp(
          home: Scaffold(
            body: ImportScheduleSheet(
              service: service,
              choosePhoto: () async => Photo(jpeg()),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Choose a photo'));
      await tester.pumpAndSettle();
      expect(find.text('COMP 380 · Tue 2 PM to 3:15 PM'), findsOneWidget);
      expect(find.text('Overlaps COMP 110'), findsOneWidget);
      expect(find.text('Add 1 class'), findsOneWidget);
    });
  });

  test('transcribe sends audio and ignores silence', () async {
    final replies = ['{"text":" Hello "}', '{"text":" "}'];
    final ai = AiProxyClient(
      baseUrl: 'https://app.test/api/ai',
      client: MockClient((request) async {
        expect(request.headers['Content-Type'], startsWith('audio/wav'));
        return http.Response(replies.removeAt(0), 200);
      }),
    );
    final audio = Uint8List.fromList([1, 2, 3]);
    expect(await ai.transcribe(audio, mimeType: 'audio/wav'), 'Hello');
    expect(await ai.transcribe(audio, mimeType: 'audio/wav'), isNull);
  });

  test('calendar export has one event per meal, on the right dates', () {
    final plan = BBAppState().weekPlan;
    // A Thursday, so the week wraps past Sunday and the month end.
    final ics = weekPlanToIcs(plan, from: DateTime(2026, 12, 31, 18));
    expect('BEGIN:VEVENT'.allMatches(ics), hasLength(plan.meals.length));
    expect('END:VEVENT'.allMatches(ics), hasLength(plan.meals.length));
    final monday = plan.days[0].first;
    expect(ics,
        contains('DTSTART:20270104T${'${monday.hour}'.padLeft(2, '0')}0000'));
    expect(ics.split('\r\n').every((line) => line.length <= 75), isTrue);
    expect(ics, isNot(contains(RegExp(r'[^\r]\n'))));
  });

  test('next meal skips past ones and wraps to next week', () {
    final plan = BBAppState().weekPlan;
    final first = plan.days[0].first;
    final early = plan.nextMeal(DateTime(2026, 9, 14, 0))!; // Monday
    expect((early.day, early.meal), (0, first));
    final late = plan.nextMeal(DateTime(2026, 9, 20, 23))!; // Sunday
    expect((late.day, late.meal), (0, first));
  });

  test('map pins are spread apart but stay near their building', () {
    for (final zoom in [16.0, 17.0, 18.0]) {
      final real = [
        for (final v in CsunDining.venues)
          const Epsg3857().latLngToOffset(LatLng(v.lat, v.lng), zoom),
      ];
      final pins = spreadPins([...real, real.first], gap: 44);
      for (final (i, pin) in pins.indexed) {
        for (final other in pins.skip(i + 1)) {
          expect((pin - other).distance, greaterThan(43));
        }
      }
      for (final (i, place) in real.indexed) {
        expect((pins[i] - place).distance, lessThan(80));
      }
    }
  });
}
