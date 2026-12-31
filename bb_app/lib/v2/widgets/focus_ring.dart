import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../theme/bb_theme.dart';

/// Draws a ring around the control that a key press moved the focus to.
/// Material would only tint it, at a contrast of 1.4:1 or less, where WCAG asks
/// for 3:1.
class FocusRing extends StatefulWidget {
  const FocusRing({super.key, required this.child});

  final Widget child;

  @override
  State<FocusRing> createState() => FocusRingState();
}

class FocusRingState extends State<FocusRing> {
  /// Where the ring is, or null when no control has the keyboard focus.
  final ring = ValueNotifier<Rect?>(null);
  bool _byKey = false;
  bool _waiting = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusMoved);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusMoved);
    ring.dispose();
    super.dispose();
  }

  void _focusMoved() {
    // A click moves the focus too, but the mouse shows where it is.
    _byKey = HardwareKeyboard.instance.logicalKeysPressed.isNotEmpty;
    _lookAfterFrame();
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _pointerUsed(PointerDownEvent _) {
    _byKey = false;
    ring.value = null;
  }

  /// While a ring shows, this looks again after each frame, because the
  /// control can scroll or move. It never asks for a frame of its own.
  void _lookAfterFrame() {
    if (_waiting) return;
    _waiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      if (!mounted) return;
      ring.value = _find();
      if (ring.value != null) _lookAfterFrame();
    });
  }

  Rect? _find() {
    final node = FocusManager.instance.primaryFocus;
    final focused = node?.context;
    if (!_byKey ||
        node is FocusScopeNode ||
        focused == null ||
        node!.skipTraversal ||
        // Text fields have a border and a cursor.
        focused.findAncestorWidgetOfExactType<EditableText>() != null) {
      return null;
    }
    final control = focused.findRenderObject();
    if (control is! RenderBox || !control.attached || !control.hasSize) {
      return null;
    }
    final here = context.findRenderObject()!;
    Rect place(RenderBox box) => MatrixUtils.transformRect(
        box.getTransformTo(here), Offset.zero & box.size);
    var rect = place(control);
    // A control that is scrolled out of its list shows no ring over the rest.
    for (var list = RenderAbstractViewport.maybeOf(control);
        list != null;
        list = RenderAbstractViewport.maybeOf(list.parent)) {
      if (list case final RenderBox box) rect = rect.intersect(place(box));
    }
    return rect.width <= 0 || rect.height <= 0 ? null : rect;
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        Listener(onPointerDown: _pointerUsed, child: widget.child),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                  painter: _RingPainter(ring, BBColors.of(context))),
            ),
          ),
        ),
      ]);
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.ring, this.colors) : super(repaint: ring);

  final ValueNotifier<Rect?> ring;
  final BBColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = ring.value;
    if (rect == null) return;
    final shape = RRect.fromRectAndRadius(
        rect.inflate(2).intersect(Offset.zero & size).deflate(1),
        const Radius.circular(10));
    // The light line keeps the dark one visible on photos and red buttons.
    for (final (color, width) in [(colors.surface, 5.0), (colors.ink, 2.5)]) {
      canvas.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.colors != colors;
}
