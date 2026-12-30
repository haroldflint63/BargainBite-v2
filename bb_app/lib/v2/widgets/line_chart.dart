import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/bb_theme.dart';
import 'bb_widgets.dart';

/// One line. [dashed] marks values that are expected rather than measured, so
/// the lines differ by more than color.
class ChartLine {
  const ChartLine({
    required this.label,
    required this.color,
    required this.points,
    this.dashed = false,
  });

  final String label;
  final Color color;
  final bool dashed;

  /// Value by hour of the day.
  final Map<int, double> points;
}

/// Hourly lines on one scale from zero. Move over it, tap it or use the arrow
/// keys to read an hour.
class LineChart extends StatefulWidget {
  const LineChart({
    super.key,
    required this.title,
    required this.lines,
    required this.unit,
    required this.formatHour,
    this.firstHour = 5,
    this.lastHour = 20,
    this.height = 200,
  });

  final String title;
  final List<ChartLine> lines;
  final String unit;
  final String Function(int hour) formatHour;
  final int firstHour;
  final int lastHour;
  final double height;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart> {
  int? _hour;

  static const _axisWidth = 44.0;

  void _pick(double x, double width) {
    final hours = widget.lastHour - widget.firstHour;
    final hour = widget.firstHour +
        ((x - _axisWidth) / (width - _axisWidth) * hours).round();
    setState(() => _hour = hour.clamp(widget.firstHour, widget.lastHour));
  }

  @override
  Widget build(BuildContext context) {
    final c = BBColors.of(context);
    final hour = _hour;
    final read = [
      for (final line in widget.lines)
        if (line.points[hour] case final value?)
          '${line.label} ${value.round()} ${widget.unit}',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(widget.title, style: BBText.h3),
        const SizedBox(height: 6),
        Wrap(spacing: 16, runSpacing: 4, children: [
          for (final line in widget.lines)
            Row(mainAxisSize: MainAxisSize.min, children: [
              CustomPaint(size: const Size(24, 12), painter: _KeyPainter(line)),
              const SizedBox(width: 6),
              Text(line.label, style: BBText.caption.copyWith(color: c.ink)),
            ]),
        ]),
        const SizedBox(height: 6),
        Text(
          hour == null
              ? 'Point at or tap the chart to read an hour.'
              : '${widget.formatHour(hour)}: '
                  '${read.isEmpty ? 'no value' : read.join(', ')}',
          style: BBText.caption.copyWith(color: c.muted),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: [
            widget.title,
            for (final line in widget.lines)
              '${line.label}: ${[
                for (final MapEntry(:key, :value) in line.points.entries)
                  if (key >= widget.firstHour && key <= widget.lastHour)
                    '${widget.formatHour(key)} ${value.round()}',
              ].join(', ')} ${widget.unit}',
          ].join('. '),
          child: LayoutBuilder(builder: (context, size) {
            final width = size.maxWidth;
            return MouseRegion(
              onHover: (e) => _pick(e.localPosition.dx, width),
              onExit: (_) => setState(() => _hour = null),
              child: GestureDetector(
                onTapDown: (e) => _pick(e.localPosition.dx, width),
                onHorizontalDragUpdate: (e) => _pick(e.localPosition.dx, width),
                child: CustomPaint(
                  size: Size(width, widget.height),
                  painter: _LinePainter(widget, hour, c),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

void _stroke(Canvas canvas, Path path, Paint paint, {required bool dashed}) {
  if (!dashed) return canvas.drawPath(path, paint);
  for (final part in path.computeMetrics()) {
    for (var at = 0.0; at < part.length; at += 9) {
      canvas.drawPath(part.extractPath(at, at + 5), paint);
    }
  }
}

Paint _linePaint(Color color) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2
  ..strokeJoin = StrokeJoin.round;

class _KeyPainter extends CustomPainter {
  const _KeyPainter(this.line);

  final ChartLine line;

  @override
  void paint(Canvas canvas, Size size) => _stroke(
        canvas,
        Path()
          ..moveTo(0, size.height / 2)
          ..lineTo(size.width, size.height / 2),
        _linePaint(line.color),
        dashed: line.dashed,
      );

  @override
  bool shouldRepaint(_KeyPainter old) => old.line != line;
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.chart, this.hour, this.c);

  final LineChart chart;
  final int? hour;
  final BBColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const left = _LineChartState._axisWidth;
    const bottom = 24.0;
    const top = 8.0;
    final plot = Rect.fromLTRB(left, top, size.width - 8, size.height - bottom);
    final highest = [
      1.0,
      for (final line in chart.lines) ...line.points.values,
    ].reduce(max);
    final step = _niceStep(highest / 4);
    final ceiling = (highest / step).ceil() * step;
    double x(num h) =>
        plot.left +
        (h - chart.firstHour) / (chart.lastHour - chart.firstHour) * plot.width;
    double y(num v) => plot.bottom - v / ceiling * plot.height;

    void label(String text, Offset at, {required bool right}) {
      final painter = TextPainter(
        text: TextSpan(
            text: text, style: BBText.overline.copyWith(color: c.muted)),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
          canvas,
          at -
              Offset(right ? painter.width : painter.width / 2,
                  right ? painter.height / 2 : 0));
    }

    final grid = Paint()..color = c.divider;
    for (var v = 0.0; v <= ceiling; v += step) {
      canvas.drawLine(Offset(plot.left, y(v)), Offset(plot.right, y(v)), grid);
      label('${v.round()}', Offset(plot.left - 8, y(v)), right: true);
    }
    final every = plot.width < 420 ? 5 : 3;
    for (var h = chart.firstHour; h <= chart.lastHour; h += every) {
      label(chart.formatHour(h), Offset(x(h), plot.bottom + 8), right: false);
    }

    if (hour case final h?) {
      canvas.drawLine(Offset(x(h), plot.top), Offset(x(h), plot.bottom),
          Paint()..color = c.muted);
    }
    for (final line in chart.lines) {
      final path = Path();
      int? last;
      for (final h in line.points.keys.toList()..sort()) {
        if (h < chart.firstHour || h > chart.lastHour) continue;
        final at = Offset(x(h), y(line.points[h]!));
        // A missing hour leaves a gap instead of an invented value.
        last == h - 1 ? path.lineTo(at.dx, at.dy) : path.moveTo(at.dx, at.dy);
        last = h;
      }
      _stroke(canvas, path, _linePaint(line.color), dashed: line.dashed);
      if (line.points[hour] case final value?) {
        final at = Offset(x(hour!), y(value));
        canvas
          ..drawCircle(at, 6, Paint()..color = c.surface)
          ..drawCircle(at, 4, Paint()..color = line.color);
      }
    }
  }

  static double _niceStep(double rough) {
    final power = pow(10, (log(rough) / ln10).floor()).toDouble();
    return [1, 2, 5, 10].map((n) => n * power).firstWhere((s) => s >= rough);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.chart != chart || old.hour != hour || old.c != c;
}
