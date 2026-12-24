import 'package:bb_app/v2/widgets/motion.dart';
import 'package:bb_app/v2/widgets/responsive_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records where it is painted, which is what the student sees.
class _Probe extends LeafRenderObjectWidget {
  const _Probe({super.key, required this.seen});

  final List<double> seen;

  @override
  RenderObject createRenderObject(BuildContext context) => _ProbeBox(seen);
}

class _ProbeBox extends RenderBox {
  _ProbeBox(this.seen);

  final List<double> seen;

  @override
  void performLayout() => size = constraints.constrain(const Size(100, 50));

  @override
  void paint(PaintingContext context, Offset offset) => seen.add(offset.dy);
}

void main() {
  testWidgets('cards glide to their new place when the order changes',
      (tester) async {
    final a = <double>[], b = <double>[];
    Widget grid(bool swapped) {
      final cards = [
        _Probe(key: const ValueKey('a'), seen: a),
        _Probe(key: const ValueKey('b'), seen: b),
      ];
      return Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveGrid(
                children: swapped ? cards.reversed.toList() : cards),
          ),
        ),
      );
    }

    await tester.pumpWidget(grid(false));
    expect([a.last, b.last], [0, 62]);

    await tester.pumpWidget(grid(true));
    expect([a.last, b.last], [0, 62], reason: 'no jump on the first frame');

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(a.last, inExclusiveRange(0, 62));

    await tester.pumpAndSettle();
    expect([a.last, b.last], [62, 0]);
  });

  testWidgets('money counts from the old amount to the new one',
      (tester) async {
    Widget money(double value) => Directionality(
          textDirection: TextDirection.ltr,
          child: AnimatedMoney(value, style: const TextStyle()),
        );
    await tester.pumpWidget(money(10));
    expect(find.text('\$10.00'), findsOneWidget);

    await tester.pumpWidget(money(20));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('\$10.00'), findsNothing);
    expect(find.text('\$20.00'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('\$20.00'), findsOneWidget);
  });

  testWidgets('loops do not repeat when motion is reduced', (tester) async {
    debugSemanticsDisableAnimations = true;
    addTearDown(() => debugSemanticsDisableAnimations = null);
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: PulseRing(color: Colors.red, child: SizedBox.square(dimension: 9)),
    ));
    // Would time out if the ring were still repeating.
    await tester.pumpAndSettle();
    debugSemanticsDisableAnimations = null;
  });
}
