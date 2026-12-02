import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/sensors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'stats_math.dart';

class SensorChart extends StatefulWidget {
  const SensorChart({
    super.key,
    required this.samples,
    required this.spec,
    required this.accent,
    required this.axisLabel,
    required this.tooltipLabel,
    this.height = 214,
  });

  final List<ChartSample> samples;
  final SensorSpec spec;
  final Color accent;
  final String Function(DateTime time) axisLabel;
  final String Function(DateTime time) tooltipLabel;
  final double height;

  @override
  State<SensorChart> createState() => _SensorChartState();
}

class _SensorChartState extends State<SensorChart> {
  int? _selected;

  void _pick(Offset local, _ChartGeometry geometry) {
    if (widget.samples.isEmpty) return;
    final plot = geometry.plot;
    final ratio = ((local.dx - plot.left) / plot.width).clamp(0.0, 1.0);
    final index = (ratio * (widget.samples.length - 1)).round();
    if (_selected == index) return;
    setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final samples = widget.samples;
    final selected = _selected?.clamp(0, samples.length - 1);

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);
          final geometry = _ChartGeometry(size, samples, widget.spec);
          return Semantics(
            label: 'Grafik ${widget.spec.label}',
            value: samples.isEmpty
                ? 'Tidak ada data'
                : '${samples.length} titik, dari ${Fmt.value(samples.first.value, widget.spec.decimals)} sampai ${Fmt.value(samples.map((s) => s.value).reduce(math.max), widget.spec.decimals)}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => _pick(details.localPosition, geometry),
              onHorizontalDragStart: (details) =>
                  _pick(details.localPosition, geometry),
              onHorizontalDragUpdate: (details) =>
                  _pick(details.localPosition, geometry),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        samples: samples,
                        spec: widget.spec,
                        accent: widget.accent,
                        selected: selected,
                        axisLabel: widget.axisLabel,
                        geometry: geometry,
                      ),
                    ),
                  ),
                  if (selected != null && samples.isNotEmpty)
                    _Tooltip(
                      geometry: geometry,
                      sample: samples[selected],
                      spec: widget.spec,
                      label: widget.tooltipLabel(samples[selected].time),
                      size: size,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Tooltip extends StatelessWidget {
  const _Tooltip({
    required this.geometry,
    required this.sample,
    required this.spec,
    required this.label,
    required this.size,
  });

  final _ChartGeometry geometry;
  final ChartSample sample;
  final SensorSpec spec;
  final String label;
  final Size size;

  @override
  Widget build(BuildContext context) {
    const width = 116.0;
    final left = (geometry.xForSample(sample) - width / 2)
        .clamp(4.0, math.max(4.0, size.width - width - 4))
        .toDouble();
    final top = (geometry.yFor(sample.value) - 56)
        .clamp(4.0, math.max(4.0, size.height - 64))
        .toDouble();
    return Positioned(
      left: left,
      top: top,
      width: width,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  9,
                  color: AppColors.cream.withValues(alpha: 0.72),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${Fmt.number(sample.value, spec.decimals)} ${spec.unit}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.numeric(
                  12,
                  weight: 600,
                  color: Colors.white,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartGeometry {
  _ChartGeometry(this.size, this.samples, this.spec) {
    plot = Rect.fromLTRB(
      37,
      12,
      math.max(38, size.width - 8),
      size.height - 25,
    );
    if (samples.isEmpty) {
      yMin = spec.normalMin;
      yMax = spec.normalMax;
      return;
    }
    var low = samples.first.value;
    var high = samples.first.value;
    for (final sample in samples) {
      low = math.min(low, sample.value);
      high = math.max(high, sample.value);
    }
    if ((high - low).abs() < 0.0001) {
      final span = math.max(high.abs() * 0.08, 0.5);
      low -= span;
      high += span;
    }
    final padding = (high - low) * 0.14;
    yMin = low - padding;
    yMax = high + padding;
  }

  final Size size;
  final List<ChartSample> samples;
  final SensorSpec spec;
  late final Rect plot;
  late final double yMin;
  late final double yMax;

  double xForIndex(int index) {
    if (samples.length <= 1) return plot.center.dx;
    return plot.left + plot.width * (index / (samples.length - 1));
  }

  double xForSample(ChartSample sample) {
    final index = samples.indexOf(sample);
    if (index < 0) return plot.center.dx;
    return xForIndex(index);
  }

  double yFor(double value) {
    final ratio = (value - yMin) / (yMax - yMin);
    return plot.bottom - plot.height * ratio.clamp(0.0, 1.0);
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.samples,
    required this.spec,
    required this.accent,
    required this.selected,
    required this.axisLabel,
    required this.geometry,
  });

  final List<ChartSample> samples;
  final SensorSpec spec;
  final Color accent;
  final int? selected;
  final String Function(DateTime) axisLabel;
  final _ChartGeometry geometry;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = geometry.plot;
    if (plot.width <= 0 || plot.height <= 0) return;

    _paintBand(canvas, plot);
    _paintGrid(canvas, plot);

    canvas.save();
    canvas.clipRect(plot);
    _paintSeries(canvas, plot);

    if (selected != null && selected! < samples.length) {
      final x = geometry.xForIndex(selected!);
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        Paint()
          ..color = AppColors.ink.withValues(alpha: 0.18)
          ..strokeWidth = 1,
      );
      final point = Offset(x, geometry.yFor(samples[selected!].value));
      canvas.drawCircle(point, 5, Paint()..color = AppColors.card);
      canvas.drawCircle(
        point,
        4,
        Paint()
          ..color = accent
          ..style = PaintingStyle.fill,
      );
    }

    if (samples.isNotEmpty) {
      final last = Offset(
        geometry.xForIndex(samples.length - 1),
        geometry.yFor(samples.last.value),
      );
      canvas.drawCircle(last, 3.2, Paint()..color = accent);
      canvas.drawCircle(
        last,
        5.5,
        Paint()
          ..color = AppColors.card
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    canvas.restore();

    _paintYLabels(canvas, size, plot);
    _paintXLabels(canvas, size, plot);
  }

  void _paintBand(Canvas canvas, Rect plot) {
    final bandTopValue = math.min(spec.normalMax, geometry.yMax);
    final bandBottomValue = math.max(spec.normalMin, geometry.yMin);
    final overlaps =
        spec.normalMax > geometry.yMin && spec.normalMin < geometry.yMax;
    final coversAll =
        spec.normalMin <= geometry.yMin && spec.normalMax >= geometry.yMax;
    if (!overlaps || coversAll) return;

    final top = geometry.yFor(bandTopValue);
    final bottom = geometry.yFor(bandBottomValue);
    if (bottom - top < 0.5) return;
    canvas.drawRect(
      Rect.fromLTRB(plot.left, top, plot.right, bottom),
      Paint()..color = AppColors.leaf.withValues(alpha: 0.07),
    );
    final edge = Paint()
      ..color = AppColors.leaf.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    if (spec.normalMax < geometry.yMax) {
      canvas.drawLine(Offset(plot.left, top), Offset(plot.right, top), edge);
    }
    if (spec.normalMin > geometry.yMin) {
      canvas.drawLine(
        Offset(plot.left, bottom),
        Offset(plot.right, bottom),
        edge,
      );
    }
  }

  void _paintGrid(Canvas canvas, Rect plot) {
    final paint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var step = 0; step <= 3; step++) {
      final y = plot.top + plot.height * step / 3;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), paint);
    }
    canvas.drawLine(
      Offset(plot.left, plot.bottom),
      Offset(plot.right, plot.bottom),
      Paint()
        ..color = AppColors.line
        ..strokeWidth = 1,
    );
  }

  void _paintSeries(Canvas canvas, Rect plot) {
    if (samples.isEmpty) return;
    final line = Path();
    for (var index = 0; index < samples.length; index++) {
      final point = Offset(
        geometry.xForIndex(index),
        geometry.yFor(samples[index].value),
      );
      if (index == 0) {
        line.moveTo(point.dx, point.dy);
      } else {
        line.lineTo(point.dx, point.dy);
      }
    }

    if (samples.length > 1) {
      final area = Path.from(line)
        ..lineTo(plot.right, plot.bottom)
        ..lineTo(plot.left, plot.bottom)
        ..close();
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.18),
          accent.withValues(alpha: 0.01),
        ],
      ).createShader(plot);
      canvas.drawPath(area, Paint()..shader = shader);
    }

    canvas.drawPath(
      line,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintYLabels(Canvas canvas, Size size, Rect plot) {
    for (var step = 0; step <= 3; step++) {
      final value = geometry.yMax - (geometry.yMax - geometry.yMin) * step / 3;
      final painter = _label(Fmt.number(value, spec.decimals, grouping: false));
      painter.layout();
      final y = plot.top + plot.height * step / 3 - painter.height / 2;
      painter.paint(canvas, Offset(plot.left - 6 - painter.width, y));
    }
  }

  void _paintXLabels(Canvas canvas, Size size, Rect plot) {
    if (samples.isEmpty) return;
    final y = plot.bottom + 6;
    final first = _label(axisLabel(samples.first.time));
    first.layout();
    first.paint(canvas, Offset(plot.left, y));

    if (samples.length > 2) {
      final middle = _label(axisLabel(samples[samples.length ~/ 2].time));
      middle.layout();
      middle.paint(canvas, Offset(plot.center.dx - middle.width / 2, y));
    }

    final last = _label(axisLabel(samples.last.time));
    last.layout();
    last.paint(canvas, Offset(plot.right - last.width, y));
  }

  TextPainter _label(String text) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: AppType.inter(
          9,
          weight: 500,
          color: AppColors.mute,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.spec != spec ||
        oldDelegate.accent != accent ||
        oldDelegate.selected != selected ||
        oldDelegate.geometry.size != geometry.size;
  }
}
