
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/sensors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'stats_math.dart';

// ============================================================
// SENSOR CHART
// ============================================================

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

// ============================================================
// SENSOR CHART STATE
// ============================================================

class _SensorChartState extends State<SensorChart> {
  int? _selectedIndex;

  // ==========================================================
  // SELECT CHART POINT
  // ==========================================================

  void _pick(
      Offset local,
      _ChartGeometry geometry,
      ) {
    final samples = geometry.samples;

    if (samples.isEmpty || geometry.plot.width <= 0) {
      return;
    }

    final plot = geometry.plot;

    final ratio = ((local.dx - plot.left) / plot.width)
        .clamp(0.0, 1.0);

    final index = (ratio * (samples.length - 1)).round();

    if (_selectedIndex == index) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    // Discard invalid numeric samples.
    // Invalid values must never distort the chart scale.

    final samples = widget.samples
        .where((sample) => sample.value.isFinite)
        .toList(growable: false);

    final selectedIndex = samples.isEmpty ||
        _selectedIndex == null
        ? null
        : _selectedIndex!
        .clamp(0, samples.length - 1)
        .toInt();

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 320.0;

          final size = Size(
            width,
            widget.height,
          );

          final geometry = _ChartGeometry(
            size,
            samples,
            widget.spec,
          );

          final selectedSample = selectedIndex == null
              ? null
              : samples[selectedIndex];

          return Semantics(
            label: 'Grafik ${widget.spec.label}',
            value: _chartSemantics(samples),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,

              // Tap to inspect a data point.
              onTapDown: (details) {
                _pick(
                  details.localPosition,
                  geometry,
                );
              },

              // Drag horizontally to inspect other points.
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
                  // ------------------------------------------
                  // CHART PAINTER
                  // ------------------------------------------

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

                  // ------------------------------------------
                  // SELECTED POINT TOOLTIP
                  // ------------------------------------------

                  if (selectedSample != null &&
                      selectedIndex != null)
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

  // ==========================================================
  // ACCESSIBILITY SUMMARY
  // ==========================================================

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

// ============================================================
// CHART TOOLTIP
// ============================================================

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
    const tooltipWidth = 132.0;
    const tooltipHeight = 57.0;
    const edgePadding = 5.0;

    final availableWidth = math.max(
      1.0,
      size.width - tooltipWidth - edgePadding * 2,
    );

    final left = (
        geometry.xForIndex(index) - tooltipWidth / 2
    ).clamp(edgePadding, availableWidth + edgePadding).toDouble();

    final availableHeight = math.max(
      edgePadding,
      size.height - tooltipHeight - edgePadding,
    );

    final top = (
        geometry.yFor(sample.value) - tooltipHeight - 11
    ).clamp(edgePadding, availableHeight).toDouble();

    return Positioned(
      left: left,
      top: top,
      width: tooltipWidth,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            10,
            8,
            10,
            8,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.forestDeep,
                AppColors.ink,
              ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(13),
              topRight: Radius.circular(10),
              bottomRight: Radius.circular(13),
              bottomLeft: Radius.circular(10),
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.20),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  9,
                  weight: 500,
                  color: AppColors.cream.withValues(alpha: 0.75),
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 4),

              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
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
                        12,
                        weight: 700,
                        color: Colors.white,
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

// ============================================================
// CHART GEOMETRY
// ============================================================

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

    // --------------------------------------------------------
    // EMPTY DATA RANGE
    // --------------------------------------------------------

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

    // --------------------------------------------------------
    // CALCULATE ACTUAL DATA RANGE
    // --------------------------------------------------------

    var low = samples.first.value;
    var high = samples.first.value;

    for (final sample in samples) {
      low = math.min(low, sample.value);
      high = math.max(high, sample.value);
    }

    // --------------------------------------------------------
    // CONSTANT DATA RANGE
    // --------------------------------------------------------

    if ((high - low).abs() < 0.0001) {
      final span = math.max(
        high.abs() * 0.08,
        0.5,
      );

      low -= span;
      high += span;
    }

    // --------------------------------------------------------
    // CHART PADDING
    // --------------------------------------------------------

    final padding = (high - low) * 0.14;

    yMin = low - padding;
    yMax = high + padding;

    // Prevent invalid chart bounds.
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

  // ----------------------------------------------------------
  // HORIZONTAL POSITION
  // ----------------------------------------------------------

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

  // ----------------------------------------------------------
  // VERTICAL POSITION
  // ----------------------------------------------------------

  double yFor(double value) {
    final span = yMax - yMin;

    if (!span.isFinite || span <= 0) {
      return plot.center.dy;
    }

    final ratio = (value - yMin) / span;

    final safeRatio = ratio
        .clamp(0.0, 1.0)
        .toDouble();

    return plot.bottom - plot.height * safeRatio;
  }
}

// ============================================================
// CHART PAINTER
// ============================================================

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

    // Normal threshold area.
    _paintBand(canvas, plot);

    // Chart grid and reference lines.
    _paintGrid(canvas, plot);

    // Clip the plotted series.
    canvas.save();
    canvas.clipRect(plot);

    // Chart line and gradient area.
    _paintSeries(canvas, plot);

    // Selected point indicator.
    if (selected != null &&
        selected! >= 0 &&
        selected! < samples.length) {
      _paintSelectedPoint(canvas, selected!);
    }

    // Latest point indicator.
    if (samples.isNotEmpty) {
      _paintLatestPoint(canvas);
    }

    canvas.restore();

    // Axis labels outside the plot area.
    _paintYLabels(canvas, plot);
    _paintXLabels(canvas, plot);
  }

  // ==========================================================
  // NORMAL RANGE BAND
  // ==========================================================

  void _paintBand(
      Canvas canvas,
      Rect plot,
      ) {
    if (!spec.thresholdEnabled) return;

    final normalMin = spec.normalMin;
    final normalMax = spec.normalMax;

    if (!normalMin.isFinite ||
        !normalMax.isFinite ||
        normalMax <= normalMin) {
      return;
    }

    final overlaps = normalMax > geometry.yMin &&
        normalMin < geometry.yMax;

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

    // Soft normal-area background.
    canvas.drawRect(
      bandRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.leaf.withValues(alpha: 0.025),
            AppColors.leaf.withValues(alpha: 0.085),
            AppColors.leaf.withValues(alpha: 0.025),
          ],
        ).createShader(bandRect),
    );

    // Threshold upper line.
    final edgePaint = Paint()
      ..color = AppColors.leaf.withValues(alpha: 0.22)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    if (normalMax < geometry.yMax) {
      canvas.drawLine(
        Offset(plot.left, top),
        Offset(plot.right, top),
        edgePaint,
      );
    }

    // Threshold lower line.
    if (normalMin > geometry.yMin) {
      canvas.drawLine(
        Offset(plot.left, bottom),
        Offset(plot.right, bottom),
        edgePaint,
      );
    }
  }

  // ==========================================================
  // CHART GRID
  // ==========================================================

  void _paintGrid(
      Canvas canvas,
      Rect plot,
      ) {
    final horizontalPaint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.65)
      ..strokeWidth = 1;

    final verticalPaint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.28)
      ..strokeWidth = 0.8;

    for (var step = 0; step <= _gridSteps; step++) {
      final ratio = step / _gridSteps;

      final y = plot.top + plot.height * ratio;

      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        horizontalPaint,
      );

      if (step > 0 && step < _gridSteps) {
        final x = plot.left + plot.width * ratio;

        canvas.drawLine(
          Offset(x, plot.top),
          Offset(x, plot.bottom),
          verticalPaint,
        );
      }
    }

    // Baseline.
    canvas.drawLine(
      Offset(plot.left, plot.bottom),
      Offset(plot.right, plot.bottom),
      Paint()
        ..color = AppColors.line.withValues(alpha: 0.95)
        ..strokeWidth = 1,
    );
  }

  // ==========================================================
  // CHART SERIES
  // ==========================================================

  void _paintSeries(
      Canvas canvas,
      Rect plot,
      ) {
    if (samples.isEmpty) return;

    final line = _buildSmoothPath();

    // --------------------------------------------------------
    // AREA GRADIENT
    // --------------------------------------------------------

    if (samples.length > 1) {
      final area = Path.from(line)
        ..lineTo(plot.right, plot.bottom)
        ..lineTo(plot.left, plot.bottom)
        ..close();

      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.20),
          accent.withValues(alpha: 0.075),
          accent.withValues(alpha: 0.008),
        ],
      ).createShader(plot);

      canvas.drawPath(
        area,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.fill,
      );
    }

    // --------------------------------------------------------
    // SOFT LINE SHADOW
    // --------------------------------------------------------

    canvas.drawPath(
      line,
      Paint()
        ..color = accent.withValues(alpha: 0.13)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          3,
        ),
    );

    // --------------------------------------------------------
    // MAIN CHART LINE
    // --------------------------------------------------------

    canvas.drawPath(
      line,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  // ==========================================================
  // SMOOTH CHART PATH
  // ==========================================================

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

    // Smooth quadratic segments through the midpoint
    // of neighboring data points.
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

    // Finish at the final point.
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

  // ==========================================================
  // SELECTED DATA POINT
  // ==========================================================

  void _paintSelectedPoint(
      Canvas canvas,
      int index,
      ) {
    final x = geometry.xForIndex(index);
    final y = geometry.yFor(samples[index].value);

    // Vertical selection line.
    canvas.drawLine(
      Offset(x, geometry.plot.top),
      Offset(x, geometry.plot.bottom),
      Paint()
        ..color = accent.withValues(alpha: 0.27)
        ..strokeWidth = 1.2,
    );

    // Soft point glow.
    canvas.drawCircle(
      Offset(x, y),
      10,
      Paint()
        ..color = accent.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          4,
        ),
    );

    // Outer white ring.
    canvas.drawCircle(
      Offset(x, y),
      6,
      Paint()
        ..color = AppColors.card
        ..style = PaintingStyle.fill,
    );

    // Selected point.
    canvas.drawCircle(
      Offset(x, y),
      4,
      Paint()
        ..color = accent
        ..style = PaintingStyle.fill,
    );

    // Small center highlight.
    canvas.drawCircle(
      Offset(x, y),
      1.4,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.90),
    );
  }

  // ==========================================================
  // LATEST DATA POINT
  // ==========================================================

  void _paintLatestPoint(Canvas canvas) {
    final lastIndex = samples.length - 1;

    final point = Offset(
      geometry.xForIndex(lastIndex),
      geometry.yFor(samples.last.value),
    );

    if (selected == lastIndex) return;

    canvas.drawCircle(
      point,
      5.8,
      Paint()
        ..color = accent.withValues(alpha: 0.12),
    );

    canvas.drawCircle(
      point,
      3.2,
      Paint()
        ..color = accent
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(
      point,
      5.2,
      Paint()
        ..color = AppColors.card
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  // ==========================================================
  // Y AXIS LABELS
  // ==========================================================

  void _paintYLabels(
      Canvas canvas,
      Rect plot,
      ) {
    for (var step = 0; step <= _gridSteps; step++) {
      final ratio = step / _gridSteps;

      final value = geometry.yMax -
          (geometry.yMax - geometry.yMin) * ratio;

      final painter = _label(
        Fmt.number(
          value,
          spec.decimals,
          grouping: false,
        ),
      );

      painter.layout();

      final y = plot.top +
          plot.height * ratio -
          painter.height / 2;

      painter.paint(
        canvas,
        Offset(
          plot.left - 7 - painter.width,
          y,
        ),
      );
    }
  }

  // ==========================================================
  // X AXIS LABELS
  // ==========================================================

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

  // ==========================================================
  // ALIGNED TEXT LABEL
  // ==========================================================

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

  // ==========================================================
  // TEXT PAINTER
  // ==========================================================

  TextPainter _label(String text) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: AppType.inter(
          9,
          weight: 550,
          color: AppColors.mute,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    );
  }

  // ==========================================================
  // REPAINT CONDITION
  // ==========================================================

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
