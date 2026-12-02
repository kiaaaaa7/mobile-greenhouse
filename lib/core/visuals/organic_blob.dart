
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ============================================================
// ORGANIC BLOB SHAPE
// ============================================================

enum OrganicBlobShape {
  soft,
  flowing,
  leaf,
  pebble,
}

// ============================================================
// ORGANIC BLOB WIDGET
// ============================================================

class OrganicBlob extends StatelessWidget {
  const OrganicBlob({
    super.key,
    required this.width,
    required this.height,
    this.shape = OrganicBlobShape.soft,
    this.color = AppColors.leafLight,
    this.gradient,
    this.borderColor = Colors.transparent,
    this.borderWidth = 0,
    this.shadowColor,
    this.shadowBlur = 0,
    this.shadowOffset = const Offset(0, 5),
    this.rotation = 0,
    this.highlight = true,
    this.opacity = 1,
    this.padding = EdgeInsets.zero,
    this.child,
    this.alignment = Alignment.center,
  });

  // ----------------------------------------------------------
  // SIZE
  // ----------------------------------------------------------

  final double width;
  final double height;

  // ----------------------------------------------------------
  // SHAPE
  // ----------------------------------------------------------

  final OrganicBlobShape shape;

  // ----------------------------------------------------------
  // FILL
  // ----------------------------------------------------------

  final Color color;
  final Gradient? gradient;
  final double opacity;

  // ----------------------------------------------------------
  // BORDER
  // ----------------------------------------------------------

  final Color borderColor;
  final double borderWidth;

  // ----------------------------------------------------------
  // SHADOW
  // ----------------------------------------------------------

  final Color? shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;

  // ----------------------------------------------------------
  // TRANSFORM
  // ----------------------------------------------------------

  final double rotation;

  // ----------------------------------------------------------
  // HIGHLIGHT
  // ----------------------------------------------------------

  final bool highlight;

  // ----------------------------------------------------------
  // CONTENT
  // ----------------------------------------------------------

  final EdgeInsetsGeometry padding;
  final Widget? child;
  final AlignmentGeometry alignment;

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      alignment: Alignment.center,
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: OrganicBlobPainter(
            shape: shape,
            color: color,
            gradient: gradient,
            borderColor: borderColor,
            borderWidth: borderWidth,
            shadowColor: shadowColor,
            shadowBlur: shadowBlur,
            shadowOffset: shadowOffset,
            highlight: highlight,
            opacity: opacity,
          ),
          child: child == null
              ? null
              : Padding(
            padding: padding,
            child: Align(
              alignment: alignment,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ORGANIC BLOB PAINTER
// ============================================================

class OrganicBlobPainter extends CustomPainter {
  const OrganicBlobPainter({
    this.shape = OrganicBlobShape.soft,
    this.color = AppColors.leafLight,
    this.gradient,
    this.borderColor = Colors.transparent,
    this.borderWidth = 0,
    this.shadowColor,
    this.shadowBlur = 0,
    this.shadowOffset = const Offset(0, 5),
    this.highlight = true,
    this.opacity = 1,
  });

  final OrganicBlobShape shape;

  final Color color;
  final Gradient? gradient;
  final double opacity;

  final Color borderColor;
  final double borderWidth;

  final Color? shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;

  final bool highlight;

  // ==========================================================
  // PAINT
  // ==========================================================

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (!size.width.isFinite || !size.height.isFinite) {
      return;
    }

    final safeOpacity = opacity.clamp(0.0, 1.0).toDouble();

    final safeBorderWidth = borderWidth.isFinite
        ? math.max(0.0, borderWidth)
        : 0.0;

    final rect = Offset.zero & size;

    // Give the blob enough room for its outline.
    final shapeRect = rect.deflate(
      safeBorderWidth / 2,
    );

    if (shapeRect.isEmpty) return;

    final path = _createBlobPath(shapeRect);

    // --------------------------------------------------------
    // SHADOW
    // --------------------------------------------------------

    _paintShadow(
      canvas,
      path,
      safeOpacity,
    );

    // --------------------------------------------------------
    // MAIN FILL
    // --------------------------------------------------------

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    if (gradient != null) {
      fillPaint.shader = gradient!.createShader(shapeRect);
      fillPaint.color = Colors.white.withValues(
        alpha: safeOpacity,
      );
    } else {
      fillPaint.color = color.withValues(
        alpha: safeOpacity,
      );
    }

    canvas.drawPath(
      path,
      fillPaint,
    );

    // --------------------------------------------------------
    // INNER SHAPE HIGHLIGHT
    // --------------------------------------------------------

    if (highlight) {
      _paintHighlight(
        canvas,
        shapeRect,
        path,
        safeOpacity,
      );
    }

    // --------------------------------------------------------
    // BORDER
    // --------------------------------------------------------

    if (safeBorderWidth > 0 &&
        borderColor.a > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = safeBorderWidth
          ..color = borderColor.withValues(
            alpha: safeOpacity,
          )
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true,
      );
    }
  }

  // ==========================================================
  // CREATE ORGANIC PATH
  // ==========================================================

  Path _createBlobPath(Rect rect) {
    final double width = rect.width;
    final double height = rect.height;

    Offset p(double x, double y) {
      return Offset(
        rect.left + width * x,
        rect.top + height * y,
      );
    }

    final path = Path();

    switch (shape) {
    // ------------------------------------------------------
    // SOFT ORGANIC SHAPE
    // ------------------------------------------------------

      case OrganicBlobShape.soft:
        path
          ..moveTo(
            p(0.49, 0.025).dx,
            p(0.49, 0.025).dy,
          )
          ..cubicTo(
            p(0.72, 0.00).dx,
            p(0.72, 0.00).dy,
            p(0.96, 0.15).dx,
            p(0.96, 0.15).dy,
            p(0.98, 0.40).dx,
            p(0.98, 0.40).dy,
          )
          ..cubicTo(
            p(1.02, 0.64).dx,
            p(1.02, 0.64).dy,
            p(0.84, 0.92).dx,
            p(0.84, 0.92).dy,
            p(0.58, 0.97).dx,
            p(0.58, 0.97).dy,
          )
          ..cubicTo(
            p(0.34, 1.02).dx,
            p(0.34, 1.02).dy,
            p(0.09, 0.88).dx,
            p(0.09, 0.88).dy,
            p(0.035, 0.65).dx,
            p(0.035, 0.65).dy,
          )
          ..cubicTo(
            p(-0.025, 0.42).dx,
            p(-0.025, 0.42).dy,
            p(0.12, 0.13).dx,
            p(0.12, 0.13).dy,
            p(0.33, 0.055).dx,
            p(0.33, 0.055).dy,
          )
          ..cubicTo(
            p(0.40, 0.03).dx,
            p(0.40, 0.03).dy,
            p(0.45, 0.015).dx,
            p(0.45, 0.015).dy,
            p(0.49, 0.025).dx,
            p(0.49, 0.025).dy,
          )
          ..close();

    // ------------------------------------------------------
    // FLOWING SHAPE
    // ------------------------------------------------------

      case OrganicBlobShape.flowing:
        path
          ..moveTo(
            p(0.08, 0.28).dx,
            p(0.08, 0.28).dy,
          )
          ..cubicTo(
            p(0.19, 0.02).dx,
            p(0.19, 0.02).dy,
            p(0.57, 0.00).dx,
            p(0.57, 0.00).dy,
            p(0.76, 0.17).dx,
            p(0.76, 0.17).dy,
          )
          ..cubicTo(
            p(0.94, 0.30).dx,
            p(0.94, 0.30).dy,
            p(1.00, 0.52).dx,
            p(1.00, 0.52).dy,
            p(0.87, 0.73).dx,
            p(0.87, 0.73).dy,
          )
          ..cubicTo(
            p(0.74, 0.94).dx,
            p(0.74, 0.94).dy,
            p(0.46, 1.00).dx,
            p(0.46, 1.00).dy,
            p(0.27, 0.84).dx,
            p(0.27, 0.84).dy,
          )
          ..cubicTo(
            p(0.06, 0.71).dx,
            p(0.06, 0.71).dy,
            p(-0.04, 0.47).dx,
            p(-0.04, 0.47).dy,
            p(0.08, 0.28).dx,
            p(0.08, 0.28).dy,
          )
          ..close();

    // ------------------------------------------------------
    // LEAF SHAPE
    // ------------------------------------------------------

      case OrganicBlobShape.leaf:
        path
          ..moveTo(
            p(0.08, 0.88).dx,
            p(0.08, 0.88).dy,
          )
          ..cubicTo(
            p(0.08, 0.58).dx,
            p(0.08, 0.58).dy,
            p(0.36, 0.12).dx,
            p(0.36, 0.12).dy,
            p(0.93, 0.065).dx,
            p(0.93, 0.065).dy,
          )
          ..cubicTo(
            p(0.91, 0.54).dx,
            p(0.91, 0.54).dy,
            p(0.64, 0.91).dx,
            p(0.64, 0.91).dy,
            p(0.25, 0.95).dx,
            p(0.25, 0.95).dy,
          )
          ..cubicTo(
            p(0.15, 0.95).dx,
            p(0.15, 0.95).dy,
            p(0.08, 0.92).dx,
            p(0.08, 0.92).dy,
            p(0.08, 0.88).dx,
            p(0.08, 0.88).dy,
          )
          ..close();

    // ------------------------------------------------------
    // PEBBLE SHAPE
    // ------------------------------------------------------

      case OrganicBlobShape.pebble:
        path
          ..moveTo(
            p(0.34, 0.035).dx,
            p(0.34, 0.035).dy,
          )
          ..cubicTo(
            p(0.57, 0.00).dx,
            p(0.57, 0.00).dy,
            p(0.83, 0.12).dx,
            p(0.83, 0.12).dy,
            p(0.94, 0.34).dx,
            p(0.94, 0.34).dy,
          )
          ..cubicTo(
            p(1.02, 0.55).dx,
            p(1.02, 0.55).dy,
            p(0.90, 0.83).dx,
            p(0.90, 0.83).dy,
            p(0.68, 0.94).dx,
            p(0.68, 0.94).dy,
          )
          ..cubicTo(
            p(0.46, 1.02).dx,
            p(0.46, 1.02).dy,
            p(0.17, 0.94).dx,
            p(0.17, 0.94).dy,
            p(0.07, 0.72).dx,
            p(0.07, 0.72).dy,
          )
          ..cubicTo(
            p(-0.015, 0.52).dx,
            p(-0.015, 0.52).dy,
            p(0.10, 0.19).dx,
            p(0.10, 0.19).dy,
            p(0.34, 0.035).dx,
            p(0.34, 0.035).dy,
          )
          ..close();
    }

    return path;
  }

  // ==========================================================
  // SHADOW
  // ==========================================================

  void _paintShadow(
      Canvas canvas,
      Path path,
      double opacity,
      ) {
    if (shadowColor == null ||
        shadowBlur <= 0 ||
        opacity <= 0) {
      return;
    }

    final blur = shadowBlur.isFinite
        ? math.max(0.0, shadowBlur)
        : 0.0;

    canvas.drawPath(
      path.shift(shadowOffset),
      Paint()
        ..color = shadowColor!.withValues(
          alpha: opacity * 0.24,
        )
        ..style = PaintingStyle.fill
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          blur,
        )
        ..isAntiAlias = true,
    );
  }

  // ==========================================================
  // HIGHLIGHT
  // ==========================================================

  void _paintHighlight(
      Canvas canvas,
      Rect rect,
      Path shapePath,
      double opacity,
      ) {
    canvas.save();

    // Keep the highlight inside the organic silhouette.
    canvas.clipPath(shapePath);

    // --------------------------------------------------------
    // TOP LIGHT
    // --------------------------------------------------------

    final glowRect = Rect.fromLTWH(
      rect.left + rect.width * 0.08,
      rect.top + rect.height * 0.04,
      rect.width * 0.70,
      rect.height * 0.42,
    );

    final shader = RadialGradient(
      center: const Alignment(-0.35, -0.65),
      radius: 1.0,
      colors: [
        Colors.white.withValues(alpha: opacity * 0.28),
        Colors.white.withValues(alpha: opacity * 0.10),
        Colors.transparent,
      ],
      stops: const [
        0.0,
        0.35,
        1.0,
      ],
    ).createShader(glowRect);

    canvas.drawRect(
      glowRect,
      Paint()
        ..shader = shader
        ..blendMode = BlendMode.softLight,
    );

    // --------------------------------------------------------
    // CURVED SPECULAR LINE
    // --------------------------------------------------------

    final highlightPath = Path()
      ..moveTo(
        rect.left + rect.width * 0.19,
        rect.top + rect.height * 0.26,
      )
      ..cubicTo(
        rect.left + rect.width * 0.34,
        rect.top + rect.height * 0.08,
        rect.left + rect.width * 0.58,
        rect.top + rect.height * 0.08,
        rect.left + rect.width * 0.75,
        rect.top + rect.height * 0.20,
      );

    canvas.drawPath(
      highlightPath,
      Paint()
        ..color = Colors.white.withValues(
          alpha: opacity * 0.17,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(
          1,
          math.min(rect.width, rect.height) * 0.012,
        )
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          3,
        ),
    );

    canvas.restore();
  }

  // ==========================================================
  // REPAINT CONDITION
  // ==========================================================

  @override
  bool shouldRepaint(
      covariant OrganicBlobPainter oldDelegate,
      ) {
    return oldDelegate.shape != shape ||
        oldDelegate.color != color ||
        oldDelegate.gradient != gradient ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.shadowBlur != shadowBlur ||
        oldDelegate.shadowOffset != shadowOffset ||
        oldDelegate.highlight != highlight ||
        oldDelegate.opacity != opacity;
  }
}
