import 'package:bb_app/v2/cooking/cook_command.dart';
import 'package:bb_app/v2/cooking/cook_device.dart';
import 'package:bb_app/v2/cooking/cook_timers.dart';
import 'package:bb_app/v2/data/amounts.dart';
import 'package:bb_app/v2/data/recipes.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:bb_app/v2/screens/recipes/cook_screen.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_page.dart';

class _Device implements CookDevice {
  final spoken = <String>[];
  final alarms = <Duration>[];
  int cancelled = 0;
  bool screenOn = false;
  void Function(String words)? say;
  bool refuses = false;

  @override
  bool get canSpeak => true;
  @override
  bool get canListen => true;
  @override
  void speak(String text) => spoken.add(text);

  @override
  void listen({
    required void Function(String words) onWords,
    required void Function() onRefused,
  }) =>
      refuses ? onRefused() : say = onWords;

  @override
  void stopListening() => say = null;

  @override
  void Function() ring(Duration wait) {
    alarms.add(wait);
    return () => cancelled++;
  }

  @override
  void keepScreenOn() => screenOn = true;
  @override
  void dispose() => screenOn = false;
}

void main() {
  test('understands short commands and ignores talk', () {
    for (final (words, command) in [
      ('next', CookCommand.next),
      ('Okay, next step.', CookCommand.next),
      ('go back', CookCommand.back),
      ('previous', CookCommand.back),
      ('read that again', CookCommand.repeat),
      ('start the timer', CookCommand.startTimer),
      ('Stop timer', CookCommand.stopTimer),
      ('pause the timer please', CookCommand.stopTimer),
      ('what are you doing next weekend with your sister', null),
      ('the pasta smells good', null),
      ('', null),
    ]) {
      expect(commandIn(words), command, reason: words);
    }
  });

  group('timers', () {
    const minute = Duration(minutes: 1);
    late List<int> done;
    late _Device device;
    late CookTimers timers;

    void run(void Function(FakeAsync time) body) => fakeAsync((time) {
          done = [];
          device = _Device();
          timers = CookTimers(ring: device.ring, onDone: done.add);
          body(time);
          timers.dispose();
        });

    test(
        'pause, continue and finish once',
        () => run((time) {
              expect(timers.left(0), isNull);
              timers.start(0, minute);
              time.elapse(const Duration(seconds: 20));
              expect(timers.left(0), const Duration(seconds: 40));

              timers.pause(0);
              expect(device.cancelled, 1);
              time.elapse(minute * 5);
              expect(timers.left(0), const Duration(seconds: 40));

              timers.start(0, minute);
              expect(device.alarms, [minute, const Duration(seconds: 40)]);
              time.elapse(minute);
              expect(done, [0]);
              expect(timers.left(0), Duration.zero);
              expect(device.cancelled, 1, reason: 'The alarm must ring.');

              timers.start(0, minute); // Again, from the full length.
              expect(timers.left(0), minute);
            }));

    test(
        'stay right when the browser runs them late',
        () => run((time) {
              timers.start(2, minute);
              // The clock moves on, and no tick runs.
              time.elapseBlocking(const Duration(seconds: 50));
              expect(timers.left(2), const Duration(seconds: 10));
              time.elapse(const Duration(seconds: 10));
              expect(done, [2]);
            }));

    test(
        'run side by side, and can get more time',
        () => run((time) {
              timers
                ..start(0, minute)
                ..start(1, minute * 2)
                ..extend(0, minute * 2);
              expect(timers.running, {0, 1});
              time.elapse(minute * 2);
              expect(done, [1]);
              expect(timers.left(0), minute);
            }));
  });

  group('the cooking page', () {
    // Two steps have timers: 45 seconds and one minute.
    final recipe = SampleRecipes.all.firstWhere((r) =>
        r.videoId == null &&
        r.method.length >= 3 &&
        r.method[0].seconds == 0 &&
        r.method[1].seconds > 0);

    Future<_Device> open(WidgetTester tester,
        {int? servings, Size? size}) async {
      final device = _Device();
      final page = TestPage(nav: AppNav()..cook(recipe.id, servings: servings));
      await page.pump(tester, CookScreen(recipe, device: device),
          size: size ?? const Size(390, 844));
      return device;
    }

    testWidgets('keeps the screen on and works by touch and keyboard',
        (tester) async {
      final device = await open(tester);
      expect(device.screenOn, isTrue);
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.tap(find.text('Start step 1'));
      await tester.pumpAndSettle();
      expect(find.text(recipe.steps[0]), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text(recipe.steps[1]), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(seconds: 2));
      expect(device.alarms, [Duration(seconds: recipe.method[1].seconds)]);
      expect(find.text('Pause'), findsOneWidget);

      // The timer stays in sight on other steps.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.textContaining('Step 2: '), findsOneWidget);
      await tester.pump(Duration(seconds: recipe.method[1].seconds));
      expect(find.text('Step 2 timer is done.'), findsOneWidget);
      await TestPage.close(tester);
      expect(device.screenOn, isFalse);
    });

    testWidgets('a quick second press moves on another step', (tester) async {
      await open(tester);
      await tester.tap(find.text('Start step 1'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
      expect(find.text(recipe.steps[1]), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Gather your ingredients'), findsOneWidget);
    });

    testWidgets('a clicked button leaves the space bar to the timer',
        (tester) async {
      final device = await open(tester);
      // Browsers focus the button that is clicked.
      Future<void> click(String label) async {
        Focus.of(tester.element(find.text(label))).requestFocus();
        await tester.pump();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await click('Start step 1');
      await click('Next step');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(recipe.steps[1]), findsOneWidget);
      expect(device.alarms, hasLength(1));

      // Reached with the keyboard, the button works as usual.
      Focus.of(tester.element(find.text('Previous'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text(recipe.steps[0]), findsOneWidget);
      await TestPage.close(tester);
    });

    testWidgets('listens for commands after explaining what happens to sound',
        (tester) async {
      final device = await open(tester);
      await tester.tap(find.byTooltip('Hands-free'));
      await tester.pumpAndSettle();
      expect(find.textContaining('may send the sound'), findsOneWidget);
      expect(device.say, isNull);
      await tester.tap(find.text('Read aloud and listen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Listening. Say next'), findsOneWidget);

      device.say!('next');
      await tester.pumpAndSettle();
      expect(device.spoken.last, 'Step 1. ${recipe.steps[0]}');
      device.say!('next step');
      await tester.pumpAndSettle();
      device.say!('start the timer');
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Pause'), findsOneWidget);
      device.say!('stop timer');
      await tester.pump();
      expect(find.text('Continue'), findsOneWidget);
      device.say!('go back');
      await tester.pumpAndSettle();
      expect(find.text(recipe.steps[0]), findsOneWidget);

      await tester.tap(find.byTooltip('Turn off hands-free'));
      await tester.pump();
      expect(device.say, isNull);
      await TestPage.close(tester);
    });

    testWidgets('still reads aloud when the microphone is refused',
        (tester) async {
      final device = await open(tester);
      device.refuses = true;
      await tester.tap(find.byTooltip('Hands-free'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read aloud and listen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Listening'), findsNothing);
      expect(find.textContaining('Allow the microphone'), findsOneWidget);
      expect(device.spoken, hasLength(1));
      await TestPage.close(tester);
    });

    testWidgets('scales the amounts and the text', (tester) async {
      await open(tester, servings: recipe.servings! * 2);
      expect(
          find.text('For ${recipe.servings! * 2} servings. The steps and '
              'times are for ${recipe.servings}.'),
          findsOneWidget);
      final first = find.text(scaleAmount(recipe.items.first.text, 2));
      final before = tester.getSize(first).height;
      for (final _ in [1, 2]) {
        await tester.tap(find.byTooltip('Change the text size'));
        await tester.pump();
      }
      expect(tester.getSize(first).height, greaterThan(before * 1.4));
      await TestPage.close(tester);
    });

    testWidgets('puts the video beside the steps when there is room',
        (tester) async {
      debugNetworkImageHttpClientProvider = onePixelImages;
      addTearDown(() => debugNetworkImageHttpClientProvider = null);
      final watched = SampleRecipes.all.firstWhere((r) => r.videoId != null);
      final page = TestPage(nav: AppNav()..cook(watched.id));
      final play = find.bySemanticsLabel(RegExp('^Play the video'));
      final title = find.text('Gather your ingredients');

      await page.pump(tester, CookScreen(watched, device: _Device()),
          size: const Size(1280, 800));
      expect(
          tester.getTopRight(play).dx, lessThan(tester.getTopLeft(title).dx));

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(
          tester.getBottomLeft(play).dy, lessThan(tester.getTopLeft(title).dy));
      await tester.tap(find.byTooltip('Hide the video'));
      await tester.pump();
      expect(play, findsNothing);
      debugNetworkImageHttpClientProvider = null;
      await TestPage.close(tester);
    });
  });
}
