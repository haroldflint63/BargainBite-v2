/// Compares pages with saved pictures, to notice changes that nobody meant to
/// make. After a wanted change:
///
///     flutter test test/looks_test.dart --update-goldens
///
/// Text is drawn a little differently on each system. The pictures were made
/// on macOS, so other systems skip these tests.
library;

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bb_app/v2/app_frame.dart';
import 'package:bb_app/v2/nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/pump_page.dart';

const _phone = Size(390, 844);
const _wide = Size(1280, 800);

const _oats = 'r_overnight_oats';

final _pages = <String, (Size, bool, void Function(AppNav nav))>{
  'home_phone': (_phone, false, (nav) {}),
  'home_wide_dark': (_wide, true, (nav) {}),
  'plan_wide': (_wide, false, (nav) => nav.open(AppPage.plan)),
  'recipes_wide': (_wide, false, (nav) => nav.open(AppPage.recipes)),
  'recipe_phone_dark': (_phone, true, (nav) => nav.openRecipe(_oats)),
  'cooking_phone': (_phone, false, (nav) => nav.cook(_oats)),
  'savings_phone': (_phone, false, (nav) => nav.open(AppPage.savings)),
  'ask_phone_dark': (_phone, true, (nav) => nav.open(AppPage.ask)),
};

/// Lets the soft edges of letters differ, which each version of macOS draws in
/// its own way. Those are thin and short. What nobody meant to change fills a
/// square somewhere, or a line if it is a border.
class _SameLook extends LocalFileComparator {
  _SameLook(super.testFile);

  static const _square = 3;
  static const _line = 24;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
        imageBytes, await getGoldenBytes(golden));
    if (result.passed) return true;
    // Missing if the pictures do not have the same size.
    final difference = result.diffs?['isolatedDiff'];
    if (difference != null && !await _isChange(difference)) return true;
    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }

  /// Where the pictures are the same, [difference] is transparent.
  static Future<bool> _isChange(ui.Image difference) async {
    final pixels = (await difference.toByteData())!;
    final width = difference.width;
    // How far the difference reaches up from each pixel, and the side of the
    // largest square that ends there.
    final down = Uint32List(width);
    var above = Uint32List(width + 1);
    for (var y = 0; y < difference.height; y++) {
      final squares = Uint32List(width + 1);
      var across = 0;
      for (var x = 0; x < width; x++) {
        if (pixels.getUint8((y * width + x) * 4 + 3) == 0) {
          across = down[x] = 0;
          continue;
        }
        final square = 1 + min<int>(squares[x], min(above[x], above[x + 1]));
        if (square == _square || ++across == _line || ++down[x] == _line) {
          return true;
        }
        squares[x + 1] = square;
      }
      above = squares;
    }
    return false;
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFiles();
    goldenFileComparator =
        _SameLook((goldenFileComparator as LocalFileComparator)
            .basedir
            // The folder is taken from the name of a file in it.
            .resolve('looks_test.dart'));
  });

  for (final MapEntry(key: name, value: (size, dark, open)) in _pages.entries) {
    testWidgets(name, skip: !Platform.isMacOS, (tester) async {
      debugNetworkImageHttpClientProvider = onePixelImages;
      final app = TestPage();
      if (dark) app.state.toggleDarkMode();
      open(app.nav);
      await app.pumpApp(tester, size: size);
      // Photos load in real time.
      await tester.runAsync(() async {
        for (final photo in find.byType(Image).evaluate()) {
          await precacheImage((photo.widget as Image).image, photo);
        }
      });
      await tester.pump(const Duration(seconds: 1));

      await expectLater(
          find.byType(AppFrame), matchesGoldenFile('looks/$name.png'));
      await TestPage.close(tester);
      debugNetworkImageHttpClientProvider = null;
    });
  }
}
