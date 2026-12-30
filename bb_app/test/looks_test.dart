/// Compares pages with saved pictures, to notice changes that nobody meant to
/// make. After a wanted change:
///
///     flutter test test/looks_test.dart --update-goldens
///
/// Text is drawn a little differently on each system. The pictures were made
/// on macOS, so other systems skip these tests.
library;

import 'dart:io';
import 'dart:typed_data';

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

/// Lets a few pixels differ, such as the edge of a rounded corner.
class _Tolerant extends LocalFileComparator {
  _Tolerant(super.testFile);

  static const _allowed = 0.0005;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
        imageBytes, await getGoldenBytes(golden));
    if (result.passed || result.diffPercent < _allowed) return true;
    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    goldenFileComparator =
        _Tolerant((goldenFileComparator as LocalFileComparator)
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
