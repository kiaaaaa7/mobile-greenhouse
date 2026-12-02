
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A decorative botanical divider for the GREENTEA interface.
///
/// Features:
/// - Organic curved divider lines
/// - Small botanical leaf ornament
/// - Optional endpoint dots
/// - Adjustable colors, height, thickness, and opacity
/// - Responsive canvas rendering
/// - No external image assets required
class OrganicDivider extends StatelessWidget {
  const OrganicDivider({
    super.key,
    this.width,
    this.height = 36,
    this.color,
    this.accentColor,
    this.thickness = 1.2,
    this.opacity = 0.65,
    this.showCenterLeaves = true,
    this.showEndpointDots = true,
    this.margin = EdgeInsets.zero,
    this.alignment = Alignment.center,
  })  : assert(height > 0),
        assert(thickness > 0),
        assert(opacity >= 0 && opacity <= 1);

  /// Optional fixed width.
  ///
  /// When null, the divider uses the available width.
  final double? width;

  /// Height of the divider canvas.
  final double height;

  /// Main line color.
  final Color? color;

  /// Botanical ornament color.
  final Color? accentColor;

  /// Divider line thickness.
  final double thickness;

  /// Overall opacity.
  final double opacity;

  /// Displays or hides the center leaf ornament.
  final bool showCenterLeaves;

  /// Displays or hides the endpoint dots.
  final bool showEndpointDots;

  /// Outer spacing.
  final EdgeInsetsGeometry margin;

  /// Alignment inside its available width.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final lineColor = color ?? AppColors.sage;
    final leafColor = accentColor ?? AppColors.leaf;

    return Padding(
      padding: margin,
      child: Align(
        alignment: alignment,
        child: SizedBox(
          width: width ?? double.infinity,
          height: height,
          child: ExcludeSemantics(
            child: CustomPaint(
              painter: _OrganicDividerPainter(
                color: lineColor,
                accentColor: leafColor,
                thickness: thickness,
                opacity: opacity,
                showCenterLeaves: showCenterLeaves,
                showEndpointDots: showEndpointDots,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrganicDividerPainter extends CustomPainter {
  const _OrganicDividerPainter({
    required this.color,
    required this.accentColor,
    required this.thickness,
    required this.opacity,
    required this.showCenterLeaves,
    required this.showEndpointDots,
  });

  final Color color;
  final Color accentColor;
  final double thickness;
  final double opacity;
  final bool showCenterLeaves;
  final bool showEndpointDots;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0 || opacity <= 0) {
      return;
    }

    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    final linePaint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final centerGap = showCenterLeaves
        ? math.min(23.0, size.width * 0.13)
        : 0.0;

    _drawLeftLine(
      canvas,
      size,
      center,
      centerGap,
      linePaint,
    );

    _drawRightLine(
      canvas,
      size,
      center,
      centerGap,
      linePaint,
    );

    if (showCenterLeaves) {
      _drawCenterOrnament(
        canvas,
        center,
      );
    }

    if (showEndpointDots) {
      _drawEndpointDots(
        canvas,
        size,
        center,
      );
    }
  }

  void _drawLeftLine(
      Canvas canvas,
      Size size,
      Offset center,
      double gap,
      Paint paint,
      ) {
    final path = Path()
      ..moveTo(0, center.dy + 1)
      ..cubicTo(
        size.width * 0.16,
        center.dy - 4,
        size.width * 0.28,
        center.dy + 4,
        center.dx - gap,
        center.dy,
      );

    canvas.drawPath(path, paint);
  }

  void _drawRightLine(
      Canvas canvas,
      Size size,
      Offset center,
      double gap,
      Paint paint,
      ) {
    final path = Path()
      ..moveTo(center.dx + gap, center.dy)
      ..cubicTo(
        size.width * 0.72,
        center.dy - 4,
        size.width * 0.84,
        center.dy + 4,
        size.width,
        center.dy + 1,
      );

    canvas.drawPath(path, paint);
  }

  void _drawCenterOrnament(
      Canvas canvas,
      Offset center,
      ) {
    final stemPaint = Paint()
      ..color = accentColor.withValues(alpha: opacity * 0.85)
      ..strokeWidth = thickness * 0.85
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final stem = Path()
      ..moveTo(center.dx - 13, center.dy + 2)
      ..quadraticBezierTo(
        center.dx,
        center.dy - 2,
        center.dx + 13,
        center.dy - 1,
      );

    canvas.drawPath(stem, stemPaint);

    _drawLeaf(
      canvas,
      Offset(center.dx - 7, center.dy),
      Offset(center.dx - 16, center.dy - 8),
      accentColor,
      true,
    );

    _drawLeaf(
      canvas,
      Offset(center.dx + 2, center.dy),
      Offset(center.dx + 11, center.dy - 9),
      accentColor,
      true,
    );

    _drawLeaf(
      canvas,
      Offset(center.dx - 1, center.dy + 1),
      Offset(center.dx - 10, center.dy + 8),
      color,
      false,
    );

    _drawLeaf(
      canvas,
      Offset(center.dx + 9, center.dy),
      Offset(center.dx + 17, center.dy + 7),
      color,
      false,
    );
  }

  void _drawLeaf(
      Canvas canvas,
      Offset base,
      Offset tip,
      Color leafColor,
      bool filled,
      ) {
    final direction = tip - base;
    final length = direction.distance;

    if (length <= 0) return;

    final perpendicular = Offset(
      -direction.dy / length,
      direction.dx / length,
    );

    final middle = Offset(
      (base.dx + tip.dx) / 2,
      (base.dy + tip.dy) / 2,
    );

    final leafWidth = length * 0.28;

    final path = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        middle.dx + perpendicular.dx * leafWidth,
        middle.dy + perpendicular.dy * leafWidth,
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        middle.dx - perpendicular.dx * leafWidth,
        middle.dy - perpendicular.dy * leafWidth,
        base.dx,
        base.dy,
      )
      ..close();

    final leafPaint = Paint()
      ..color = leafColor.withValues(
        alpha: opacity * (filled ? 0.62 : 0.35),
      )
      ..style = filled
          ? PaintingStyle.fill
          : PaintingStyle.stroke
      ..strokeWidth = thickness * 0.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, leafPaint);

    final veinPaint = Paint()
      ..color = leafColor.withValues(alpha: opacity * 0.75)
      ..strokeWidth = 0.55
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final vein = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(
        middle.dx,
        middle.dy,
        tip.dx,
        tip.dy,
      );

    canvas.drawPath(vein, veinPaint);
  }

  void _drawEndpointDots(
      Canvas canvas,
      Size size,
      Offset center,
      ) {
    final dotPaint = Paint()
      ..color = accentColor.withValues(alpha: opacity * 0.75)
      ..style = PaintingStyle.fill;

    const dotRadius = 1.8;

    canvas.drawCircle(
      Offset(0, center.dy + 1),
      dotRadius,
      dotPaint,
    );

    canvas.drawCircle(
      Offset(size.width, center.dy + 1),
      dotRadius,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(
      covariant _OrganicDividerPainter oldDelegate,
      ) {
    return color != oldDelegate.color ||
        accentColor != oldDelegate.accentColor ||
        thickness != oldDelegate.thickness ||
        opacity != oldDelegate.opacity ||
        showCenterLeaves != oldDelegate.showCenterLeaves ||
        showEndpointDots != oldDelegate.showEndpointDots;
  }
}
