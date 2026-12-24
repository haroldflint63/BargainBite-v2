import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/bb_theme.dart';

/// Repeats an animation, unless the student asked for less motion.
void loopMotion(AnimationController controller) {
  if (!SemanticsBinding.instance.disableAnimations) controller.repeat();
}

/// A dollar amount that counts from its old value to its new one.
class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney(this.value, {super.key, required this.style});

  final double value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: BBTokens.slow,
      curve: Curves.easeOutCubic,
      builder: (context, shown, _) => Text(
        '\$${shown.toStringAsFixed(2)}',
        // Equal-width digits stop the number from shaking as it counts.
        style:
            style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
    );
  }
}

/// A ring that spreads out from [child] while something is live.
class PulseRing extends StatelessWidget {
  const PulseRing({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.6),
              ),
            )
                .animate(onPlay: loopMotion)
                .scaleXY(
                    begin: 0.8,
                    end: 1.4,
                    duration: 1200.ms,
                    curve: Curves.easeOut)
                .fadeOut(duration: 1200.ms),
          ),
        ),
        child,
      ],
    );
  }
}

/// Slides [child] from its old place to its new one when its parent moves it.
///
/// Must be a direct child of a [Column] or [Wrap], with a key that follows the
/// item. Without this, a sorted list just swaps its contents.
class GlideOnMove extends StatefulWidget {
  const GlideOnMove({super.key, required this.child});

  final Widget child;

  @override
  State<GlideOnMove> createState() => _GlideOnMoveState();
}

class _GlideOnMoveState extends State<GlideOnMove>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: BBTokens.med, value: 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _Glide(controller: _controller, child: widget.child);
}

class _Glide extends SingleChildRenderObjectWidget {
  const _Glide({required this.controller, required super.child});

  final AnimationController controller;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlide(controller);
}

class _RenderGlide extends RenderProxyBox {
  _RenderGlide(this._controller);

  final AnimationController _controller;

  Offset? _place;
  double? _width;
  Offset _from = Offset.zero;
  bool _starting = false;

  Offset get _shift => _starting
      ? _from
      : _from * (1 - Curves.easeInOutCubic.transform(_controller.value));

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _controller.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // The parent sets the new place during layout, so paint sees it first.
    final place = (parentData! as BoxParentData).offset;
    final old = _place;
    // A new width means the window was resized, which should not animate.
    if (old != null && old != place && _width == size.width) {
      _from = _shift + old - place;
      if (!_starting) {
        _starting = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _starting = false;
          if (attached) _controller.forward(from: 0);
        });
      }
    }
    _place = place;
    _width = size.width;
    super.paint(context, offset + _shift);
  }
}
