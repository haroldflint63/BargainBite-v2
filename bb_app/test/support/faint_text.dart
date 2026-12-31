import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Texts and icons on the screen that do not stand out from what is behind
/// them. WCAG 2.2 asks for a contrast of 4.5, and of 3 for large text and for
/// icons.
///
/// The color of a text comes from its style, and the color behind it from a
/// picture of the screen. Flutter's own `textContrastGuideline` guesses both
/// from the picture. Linux draws thin letters with so few full pixels that it
/// takes their soft edges for the text.
Future<Set<String>> faintTexts(WidgetTester tester) async {
  final view = tester.binding.renderViews.single;
  final screen = view.paintBounds;
  final pixels = (await tester.runAsync(() async {
    final picture = await (view.debugLayer! as OffsetLayer).toImage(screen);
    final data = await picture.toByteData();
    picture.dispose();
    return data!;
  }))!;

  final faint = <String>{};
  void check(Element element, String text, TextStyle style, double size) {
    final object = element.renderObject! as RenderBox;
    final opacity = _opacity(object);
    if (opacity == 0 || _isInactive(element)) return;

    final box = MatrixUtils.transformRect(
            object.getTransformTo(null), Offset.zero & object.size)
        .intersect(screen);
    final isIcon = element.findAncestorWidgetOfExactType<Icon>() != null;
    final behind = _mostCommonColor(pixels, screen.width.round(), box,
        // A filled icon covers most of its box, but not the edge.
        onlyEdge: isIcon);
    final color = style.color!;
    final drawn =
        Color.alphaBlend(color.withValues(alpha: color.a * opacity), behind);

    final isBold = (style.fontWeight ?? FontWeight.normal).value >= 700;
    final isLarge = size >= 24 || isBold && size >= 18.66;
    final needed = isIcon || isLarge ? 3.0 : 4.5;
    final contrast = _contrast(drawn, behind);
    if (contrast < needed) {
      final name =
          isIcon ? 'icon ${text.runes.first.toRadixString(16)}' : '"$text"';
      faint.add('$name has ${contrast.toStringAsFixed(2)} instead of $needed: '
          '${_hex(drawn)} on ${_hex(behind)}');
    }
  }

  final texts = {
    ...find.byType(RichText).hitTestable().evaluate(),
    // A field takes the taps on its label and its hint.
    ...find
        .descendant(
            of: find.byType(InputDecorator).hitTestable(),
            matching: find.byType(RichText))
        .evaluate(),
  };
  for (final element in texts) {
    final paragraph = element.renderObject! as RenderParagraph;
    for (final (text, style) in _parts(paragraph.text)) {
      check(element, text, style, paragraph.textScaler.scale(style.fontSize!));
    }
  }
  for (final element in find.byType(EditableText).hitTestable().evaluate()) {
    final EditableText(:controller, :style) = element.widget as EditableText;
    if (controller.text.isNotEmpty) {
      check(element, controller.text, style, style.fontSize!);
    }
  }
  return faint;
}

/// Each piece of a text with the style it is drawn in.
Iterable<(String, TextStyle)> _parts(InlineSpan span,
    [TextStyle above = const TextStyle()]) sync* {
  if (span is! TextSpan) return;
  final style = above.merge(span.style);
  final text = span.text ?? '';
  if (text.trim().isNotEmpty) yield (text, style);
  for (final child in span.children ?? const <InlineSpan>[]) {
    yield* _parts(child, style);
  }
}

/// Whether [element] is part of a button that cannot be pressed. WCAG asks
/// nothing of those.
bool _isInactive(Element element) {
  var inactive = false;
  element.visitAncestorElements((above) {
    final widget = above.widget;
    inactive = widget is Semantics && widget.properties.enabled == false;
    return !inactive;
  });
  return inactive;
}

double _opacity(RenderObject object) {
  var opacity = 1.0;
  for (var above = object.parent; above != null; above = above.parent) {
    if (above is RenderOpacity) opacity *= above.opacity;
    if (above is RenderAnimatedOpacity) opacity *= above.opacity.value;
  }
  return opacity;
}

/// In the box of a text this is the color behind it, because letters cover
/// less than half.
Color _mostCommonColor(ByteData pixels, int width, Rect box,
    {required bool onlyEdge}) {
  final counts = <int, int>{};
  final (left, right) = (box.left.floor(), box.right.ceil() - 1);
  final (top, bottom) = (box.top.floor(), box.bottom.ceil() - 1);
  for (var y = top; y <= bottom; y++) {
    for (var x = left; x <= right; x++) {
      final inside = x > left && x < right && y > top && y < bottom;
      if (onlyEdge && inside) continue;
      final rgba = pixels.getUint32((y * width + x) * 4);
      counts[rgba] = (counts[rgba] ?? 0) + 1;
    }
  }
  final rgba = counts.keys.reduce((a, b) => counts[a]! >= counts[b]! ? a : b);
  return Color(0xff000000 | rgba >> 8);
}

double _contrast(Color a, Color b) {
  final (one, two) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return one > two ? one / two : two / one;
}

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';
