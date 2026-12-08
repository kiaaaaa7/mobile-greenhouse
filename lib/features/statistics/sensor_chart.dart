import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/sensors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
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
  int? _selectedIndex;

  void _pick(
    Offset local,
    _ChartGeometry geometry,
  ) {
    final samples = geometry.samples;

    if (samples.isEmpty || geometry.plot.width <= 0) {
      return;
    }

    final plot = geometry.plot;

    final ratio = ((local.dx - plot.left) / plot.width).clamp(0.0, 1.0);

    final index = (ratio * (samples.length - 1)).round();

    if (_selectedIndex == index) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Non-finite values would stretch the y scale, so they are dropped here.
    final samples = widget.samples
        .where((sample) => sample.value.isFinite)
        .toList(growable: false);

    final selectedIndex = samples.isEmpty || _selectedIndex == null
        ? null
        : _selectedIndex!.clamp(0, samples.length - 1).toInt();

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width =
              constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0;

          final size = Size(
            width,
            widget.height,
          );

          final geometry = _ChartGeometry(
            size,
            samples,
            widget.spec,
          );

          final selectedSample =
              selectedIndex == null ? null : samples[selectedIndex];

          return Semantics(
            label: 'Grafik ${widget.spec.label}',
            value: _chartSemantics(samples),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) {
                _pick(
                  details.localPosition,
                  geometry,
                );
              },
              onHorizontalDragStart: (details) {
                _pick(
                  details.localPosition,
                  geometry,
                );
              },
              onHorizontalDragUpdate: (details) {
                _pick(
                  details.localPosition,
                  geometry,
                );
              },
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        samples: samples,
                        spec: widget.spec,
                        accent: widget.accent,
                        selected: selectedIndex,
                        axisLabel: widget.axisLabel,
                        geometry: geometry,
                      ),
                    ),
                  ),
                  if (selectedSample != null && selectedIndex != null)
                    _ChartTooltip(
                      geometry: geometry,
                      sample: selectedSample,
                      spec: widget.spec,
                      label: widget.tooltipLabel(
                        selectedSample.time,
                      ),
                      index: selectedIndex,
                      size: size,
                      accent: widget.accent,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _chartSemantics(List<ChartSample> samples) {
    if (samples.isEmpty) {
      return 'Tidak ada data';
    }

    var minimum = samples.first.value;
    var maximum = samples.first.value;

    for (final sample in samples.skip(1)) {
      minimum = math.min(minimum, sample.value);
      maximum = math.max(maximum, sample.value);
    }

    return '${samples.length} titik data. '
        'Nilai minimum ${Fmt.value(minimum, widget.spec.decimals)}. '
        'Nilai maksimum ${Fmt.value(maximum, widget.spec.decimals)}.';
  }
}

class _ChartTooltip extends StatelessWidget {
  const _ChartTooltip({
    required this.geometry,
    required this.sample,
    required this.spec,
    required this.label,
    required this.index,
    required this.size,
    required this.accent,
  });

  final _ChartGeometry geometry;
  final ChartSample sample;
  final SensorSpec spec;
  final String label;
  final int index;
  final Size size;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const tooltipWidth = 140.0;
    const tooltipHeight = 56.0;
    const edgePadding = 5.0;

    final availableWidth = math.max(
      1.0,
      size.width - tooltipWidth - edgePadding * 2,
    );

    final left = (geometry.xForIndex(index) - tooltipWidth / 2)
        .clamp(edgePadding, availableWidth + edgePadding)
        .toDouble();

    final availableHeight = math.max(
      edgePadding,
      size.height - tooltipHeight - edgePadding,
    );

    final top = (geometry.yFor(sample.value) - tooltipHeight - 11)
        .clamp(edgePadding, availableHeight)
        .toDouble();

    return Positioned(
      left: left,
      top: top,
      width: tooltipWidth,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.inner),
            border: Border.all(color: AppColors.line),
            boxShadow: const [AppColors.cardShadow],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.caption(size: 10.5),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${Fmt.number(sample.value, spec.decimals)} '
                      '${spec.unit}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.numeric(
                        13,
                        weight: 700,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartGeometry {
  _ChartGeometry(
    this.size,
    this.samples,
    this.spec,
  ) {
    const leftMargin = 43.0;
    const rightMargin = 10.0;
    const topMargin = 16.0;
    const bottomMargin = 27.0;

    final right = math.max(
      leftMargin + 1,
      size.width - rightMargin,
    );

    final bottom = math.max(
      topMargin + 1,
      size.height - bottomMargin,
    );

    plot = Rect.fromLTRB(
      leftMargin,
      topMargin,
      right,
      bottom,
    );

    if (samples.isEmpty) {
      final hasThreshold = spec.thresholdEnabled &&
          spec.normalMin.isFinite &&
          spec.normalMax.isFinite &&
          spec.normalMax > spec.normalMin;

      if (hasThreshold) {
        yMin = spec.normalMin;
        yMax = spec.normalMax;
      } else {
        yMin = 0;
        yMax = 1;
      }

      return;
    }

    var low = samples.first.value;
    var high = samples.first.value;

    for (final sample in samples) {
      low = math.min(low, sample.value);
      high = math.max(high, sample.value);
    }

    // A flat series needs an artificial span or the line collapses.
    if ((high - low).abs() < 0.0001) {
      final span = math.max(
        high.abs() * 0.08,
        0.5,
      );

      low -= span;
      high += span;
    }

    final padding = (high - low) * 0.14;

    yMin = low - padding;
    yMax = high + padding;

    if (!yMin.isFinite || !yMax.isFinite || yMax <= yMin) {
      final fallback = low.isFinite ? low : 0.0;

      yMin = fallback - 1;
      yMax = fallback + 1;
    }
  }

  final Size size;
  final List<ChartSample> samples;
  final SensorSpec spec;

  late final Rect plot;
  late final double yMin;
  late final double yMax;

  double xForIndex(int index) {
    if (samples.length <= 1) {
      return plot.center.dx;
    }

    final safeIndex = index.clamp(
      0,
      samples.length - 1,
    );

    final ratio = safeIndex / (samples.length - 1);

    return plot.left + plot.width * ratio;
  }

  double yFor(double value) {
    final span = yMax - yMin;

    if (!span.isFinite || span <= 0) {
      return plot.center.dy;
    }

    final ratio = (value - yMin) / span;

    final safeRatio = ratio.clamp(0.0, 1.0).toDouble();

    return plot.bottom - plot.height * safeRatio;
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

  static const int _gridSteps = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = geometry.plot;

    if (plot.width <= 0 || plot.height <= 0) {
      return;
    }

    _paintBand(canvas, plot);
    _paintGrid(canvas, plot);

    canvas.save();
    canvas.clipRect(plot);

    _paintSeries(canvas, plot);

    if (selected != null && selected! >= 0 && selected! < samples.length) {
      _paintSelectedPoint(canvas, selected!);
    }

    if (samples.isNotEmpty) {
      _paintLatestPoint(canvas);
    }

    canvas.restore();

    _paintYLabels(canvas, plot);
    _paintXLabels(canvas, plot);
  }

  void _paintBand(
    Canvas canvas,
    Rect plot,
  ) {
    if (!spec.thresholdEnabled) return;

    final normalMin = spec.normalMin;
    final normalMax = spec.normalMax;

    if (!normalMin.isFinite || !normalMax.isFinite || normalMax <= normalMin) {
      return;
    }

    final overlaps = normalMax > geometry.yMin && normalMin < geometry.yMax;

    if (!overlaps) return;

    final bandTopValue = math.min(
      normalMax,
      geometry.yMax,
    );

    final bandBottomValue = math.max(
      normalMin,
      geometry.yMin,
    );

    final top = geometry.yFor(bandTopValue);
    final bottom = geometry.yFor(bandBottomValue);

    if (bottom - top < 0.5) return;

    final bandRect = Rect.fromLTRB(
      plot.left,
      top,
      plot.right,
      bottom,
    );

    canvas.drawRect(
      bandRect,
      Paint()..color = AppColors.success.withValues(alpha: 0.07),
    );

    final edgePaint = Paint()
      ..color = AppColors.success.withValues(alpha: 0.28)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    if (normalMax < geometry.yMax) {
      canvas.drawLine(
        Offset(plot.left, top),
        Offset(plot.right, top),
        edgePaint,
      );
    }

    if (normalMin > geometry.yMin) {
      canvas.drawLine(
        Offset(plot.left, bottom),
        Offset(plot.right, bottom),
        edgePaint,
      );
    }
  }

  void _paintGrid(
    Canvas canvas,
    Rect plot,
  ) {
    final gridPaint = Paint()
      ..color = AppColors.lineSoft
      ..strokeWidth = 1;

    for (var step = 0; step <= _gridSteps; step++) {
      final ratio = step / _gridSteps;

      final y = plot.top + plot.height * ratio;

      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        gridPaint,
      );
    }

    canvas.drawLine(
      Offset(plot.left, plot.bottom),
      Offset(plot.right, plot.bottom),
      Paint()
        ..color = AppColors.line
        ..strokeWidth = 1,
    );
  }

  void _paintSeries(
    Canvas canvas,
    Rect plot,
  ) {
    if (samples.isEmpty) return;

    final line = _buildSmoothPath();

    if (samples.length > 1) {
      final area = Path.from(line)
        ..lineTo(plot.right, plot.bottom)
        ..lineTo(plot.left, plot.bottom)
        ..close();

      canvas.drawPath(
        area,
        Paint()
          ..color = accent.withValues(alpha: 0.09)
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(
      line,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  Path _buildSmoothPath() {
    final path = Path();

    if (samples.isEmpty) {
      return path;
    }

    final points = <Offset>[];

    for (var index = 0; index < samples.length; index++) {
      points.add(
        Offset(
          geometry.xForIndex(index),
          geometry.yFor(samples[index].value),
        ),
      );
    }

    path.moveTo(
      points.first.dx,
      points.first.dy,
    );

    if (points.length == 1) {
      return path;
    }

    // Quadratic segments through neighbour midpoints give a smooth line
    // without overshooting the data.
    for (var index = 1; index < points.length - 1; index++) {
      final previous = points[index - 1];
      final current = points[index];
      final midpoint = Offset(
        (previous.dx + current.dx) / 2,
        (previous.dy + current.dy) / 2,
      );

      path.quadraticBezierTo(
        previous.dx,
        previous.dy,
        midpoint.dx,
        midpoint.dy,
      );
    }

    final penultimate = points[points.length - 2];
    final last = points.last;

    path.quadraticBezierTo(
      penultimate.dx,
      penultimate.dy,
      last.dx,
      last.dy,
    );

    return path;
  }

  void _paintSelectedPoint(
    Canvas canvas,
    int index,
  ) {
    final x = geometry.xForIndex(index);
    final y = geometry.yFor(samples[index].value);

    canvas.drawLine(
      Offset(x, geometry.plot.top),
      Offset(x, geometry.plot.bottom),
      Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..strokeWidth = 1,
    );

    canvas.drawCircle(
      Offset(x, y),
      6,
      Paint()
        ..color = AppColors.card
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(
      Offset(x, y),
      4,
      Paint()
        ..color = accent
        ..style = PaintingStyle.fill,
    );
  }

  void _paintLatestPoint(Canvas canvas) {
    final lastIndex = samples.length - 1;

    final point = Offset(
      geometry.xForIndex(lastIndex),
      geometry.yFor(samples.last.value),
    );

    if (selected == lastIndex) return;

    canvas.drawCircle(
      point,
      5,
      Paint()
        ..color = AppColors.card
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(
      point,
      3.4,
      Paint()
        ..color = accent
        ..style = PaintingStyle.fill,
    );
  }

  void _paintYLabels(
    Canvas canvas,
    Rect plot,
  ) {
    for (var step = 0; step <= _gridSteps; step++) {
      final ratio = step / _gridSteps;

      final value =
          geometry.yMax - (geometry.yMax - geometry.yMin) * ratio;

      final painter = _label(
        Fmt.number(
          value,
          spec.decimals,
          grouping: false,
        ),
      );

      painter.layout();

      final y = plot.top + plot.height * ratio - painter.height / 2;

      painter.paint(
        canvas,
        Offset(
          plot.left - 7 - painter.width,
          y,
        ),
      );
    }
  }

  void _paintXLabels(
    Canvas canvas,
    Rect plot,
  ) {
    if (samples.isEmpty) return;

    final y = plot.bottom + 7;

    final first = _label(
      axisLabel(samples.first.time),
    );

    first.layout();

    _paintAlignedLabel(
      canvas,
      first,
      plot.left,
      y,
      TextAlign.left,
    );

    if (samples.length > 2) {
      final middle = _label(
        axisLabel(samples[samples.length ~/ 2].time),
      );

      middle.layout();

      _paintAlignedLabel(
        canvas,
        middle,
        plot.center.dx,
        y,
        TextAlign.center,
      );
    }

    if (samples.length > 1) {
      final last = _label(
        axisLabel(samples.last.time),
      );

      last.layout();

      _paintAlignedLabel(
        canvas,
        last,
        plot.right,
        y,
        TextAlign.right,
      );
    }
  }

  void _paintAlignedLabel(
    Canvas canvas,
    TextPainter painter,
    double x,
    double y,
    TextAlign align,
  ) {
    final double left;

    switch (align) {
      case TextAlign.left:
        left = x;
      case TextAlign.center:
        left = x - painter.width / 2;
      case TextAlign.right:
        left = x - painter.width;
      default:
        left = x;
    }

    painter.paint(
      canvas,
      Offset(left, y),
    );
  }

  TextPainter _label(String text) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: AppType.inter(
          10,
          weight: 550,
          color: AppColors.mute,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.spec != spec ||
        oldDelegate.accent != accent ||
        oldDelegate.selected != selected ||
        oldDelegate.geometry.size != geometry.size ||
        oldDelegate.axisLabel != axisLabel;
  }
}
