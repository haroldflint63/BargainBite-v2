// A photo says where it was taken. These tests hold that this never leaves
// the device. e2e/photos.spec.mjs does the same in a browser.
import 'dart:convert';
import 'dart:typed_data';

import 'package:bb_app/v2/data/bb_state.dart';
import 'package:bb_app/v2/screens/meal_plan/import_schedule_sheet.dart';
import 'package:bb_app/v2/screens/recipes/add_food_panel.dart';
import 'package:bb_app/v2/screens/savings/receipt_screen.dart';
import 'package:bb_app/v2/services/photo.dart';
import 'package:bb_app/v2/theme/bb_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'support/pictures.dart';

Uint8List _file(String start, {int length = 64}) =>
    Uint8List(length)..setAll(0, latin1.encode(start));

Matcher _refusedWith(String words) => throwsA(isA<UnusablePhoto>()
    .having((problem) => problem.message, 'message', contains(words)));

void main() {
  test('a JPEG loses its details and keeps its picture', () {
    const colors = (0xE2, 'ICC_PROFILE');
    final photo = Photo(jpeg(blocks: [
      (0xE1, 'Exif\x00\x00 34.2417 N 118.5283 W'),
      colors,
      (0xE1, 'http://ns.adobe.com/xap/1.0/\x00 at home'),
      (0xED, 'Photoshop 3.0\x00 Northridge'),
      (0xFE, 'By Demo Student'),
    ]));
    expect(photo.bytes, jpeg(blocks: [colors]));
    expect(photo.dataUrl, startsWith('data:image/jpeg;base64,/9j/'));
  });

  test('a damaged JPEG does not stop the app', () {
    final whole = jpeg(blocks: [(0xE1, 'Exif')]);
    for (var length = 3; length < whole.length; length++) {
      final bytes = Photo(whole.sublist(0, length)).bytes;
      expect(latin1.decode(bytes), isNot(contains('Exif')));
    }
  });

  test('PNG and WebP pictures are taken as they are', () {
    for (final (file, type) in [
      (_file('\x89PNG\r\n\x1a\n'), 'image/png'),
      (_file('RIFF\x38\x00\x00\x00WEBP'), 'image/webp'),
    ]) {
      final photo = Photo(file);
      expect(photo.bytes, file);
      expect(photo.dataUrl, startsWith('data:$type;base64,'));
    }
  });

  test('other files and files of more than 3 MB are refused', () {
    // The first is what an iPhone saves. Chrome cannot redraw it.
    for (final start in [
      '\x00\x00\x00\x18ftypheic',
      'GIF89a',
      '%PDF-1.7',
      ''
    ]) {
      expect(() => Photo(_file(start)), _refusedWith('cannot open'));
    }
    expect(() => Photo(Uint8List(0)), _refusedWith('cannot open'));
    const most = 3 * 1024 * 1024;
    expect(Photo(_file('\x89PNG', length: most)).bytes, hasLength(most));
    expect(() => Photo(_file('\x89PNG', length: most + 1)),
        _refusedWith('too large'));
  });

  testWidgets('each screen says why a photo cannot be used', (tester) async {
    Future<Photo?> choose() async => Photo(_file('\x00\x00\x00\x18ftypheic'));
    for (final screen in [
      AddFoodPanel(choosePhoto: choose),
      ImportScheduleSheet(choosePhoto: choose),
      ReceiptScreen(choosePhoto: (_) => choose()),
    ]) {
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => BBAppState(),
        child: MaterialApp(
          theme: BBTheme.light(),
          home: Material(child: screen),
        ),
      ));
      await tester.tap(find.text('Choose a photo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('This browser cannot open that photo.'),
          findsOneWidget,
          reason: '$screen');
    }
  });
}
