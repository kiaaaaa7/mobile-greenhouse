
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

// ============================================================
// APP SURFACE
// ============================================================

class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadius.card,
    this.color = AppColors.card,
    this.border = true,
    this.clip = false,
    this.height,

    // Additional visual options.
    this.width,
    this.margin,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1,
    this.shadow = true,
    this.elevation = 1,
    this.glass = false,
    this.organicAccent = false,
    this.blur = 14,
    this.alignment,
  });

  // ----------------------------------------------------------
  // BASIC PROPERTIES
  // ----------------------------------------------------------

  final Widget child;

  final EdgeInsetsGeometry padding;

  final double radius;

  final Color color;

  final bool border;

  final bool clip;

  final double? height;

  final double? width;

  final EdgeInsetsGeometry? margin;

  final AlignmentGeometry? alignment;

  // ----------------------------------------------------------
  // BACKGROUND
  // ----------------------------------------------------------

  final Gradient? gradient;

  final bool glass;

  final double blur;

  // ----------------------------------------------------------
  // BORDER
  // ----------------------------------------------------------

  final Color? borderColor;

  final double borderWidth;

  // ----------------------------------------------------------
  // DEPTH
  // ----------------------------------------------------------

  final bool shadow;

  final double elevation;

  // ----------------------------------------------------------
  // DECORATION
  // ----------------------------------------------------------

  final bool organicAccent;

  // ==========================================================
  // EFFECTIVE GRADIENT
  // ==========================================================

  Gradient? _effectiveGradient() {
    if (gradient != null) {
      return gradient;
    }

    if (!glass) {
      return null;
    }

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        color.withValues(alpha: 0.86),
        color.withValues(alpha: 0.68),
        color.withValues(alpha: 0.78),
      ],
    );
  }

  // ==========================================================
  // SURFACE SHADOW
  // ==========================================================

  List<BoxShadow>? _shadows() {
    if (!shadow || elevation <= 0) {
      return null;
    }

    final level = elevation.clamp(0.0, 3.0).toDouble();

    return [
      BoxShadow(
        color: const Color(0x18243B2C),
        blurRadius: 15 * level,
        spreadRadius: -3 * level,
        offset: Offset(
          0,
          5 * level,
        ),
      ),
      BoxShadow(
        color: const Color(0x0C243B2C),
        blurRadius: 4 * level,
        offset: Offset(
          0,
          1.5 * level,
        ),
      ),
    ];
  }

  // ==========================================================
  // BORDER DECORATION
  // ==========================================================

  Border? _borderDecoration() {
    if (!border) return null;

    return Border.all(
      color: borderColor ??
          AppColors.line.withValues(alpha: 0.72),
      width: borderWidth,
    );
  }

  // ==========================================================
  // CONTENT
  // ==========================================================

  Widget _buildContent() {
    Widget content = Padding(
      padding: padding,
      child: child,
    );

    // Organic shapes are painted behind the content.
    if (organicAccent) {
      content = CustomPaint(
        painter: const _OrganicSurfacePainter(),
        child: content,
      );
    }

    // Blur the layer behind the surface.
    if (glass) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blur,
            sigmaY: blur,
          ),
          child: content,
        ),
      );
    } else if (clip) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(
          radius - 1 > 0 ? radius - 1 : radius,
        ),
        child: content,
      );
    }

    return content;
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final effectiveGradient = _effectiveGradient();

    final decoration = BoxDecoration(
      color: effectiveGradient == null ? color : null,
      gradient: effectiveGradient,
      borderRadius: BorderRadius.circular(radius),
      border: _borderDecoration(),
      boxShadow: _shadows(),
    );

    return Container(
      width: width,
      height: height,
      margin: margin,
      alignment: alignment,
      decoration: decoration,
      child: _buildContent(),
    );
  }
}

// ============================================================
// ORGANIC SURFACE PAINTER
// ============================================================

class _OrganicSurfacePainter extends CustomPainter {
  const _OrganicSurfacePainter();

  @override
  void paint(
      Canvas canvas,
      Size size,
      ) {
    if (size.isEmpty) return;

    // --------------------------------------------------------
    // TOP RIGHT ORGANIC SHAPE
    // --------------------------------------------------------

    final topPaint = Paint()
      ..color = AppColors.leafLight.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final topPath = Path()
      ..moveTo(size.width * 0.68, 0)
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.01,
        size.width * 0.98,
        size.height * 0.04,
        size.width,
        size.height * 0.20,
      )
      ..lineTo(
        size.width,
        size.height * 0.38,
      )
      ..cubicTo(
        size.width * 0.88,
        size.height * 0.31,
        size.width * 0.83,
        size.height * 0.18,
        size.width * 0.68,
        0,
      )
      ..close();

    canvas.drawPath(
      topPath,
      topPaint,
    );

    // --------------------------------------------------------
    // BOTTOM LEFT ORGANIC SHAPE
    // --------------------------------------------------------

    final bottomPaint = Paint()
      ..color = AppColors.leaf.withValues(alpha: 0.055)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final bottomPath = Path()
      ..moveTo(0, size.height * 0.72)
      ..cubicTo(
        size.width * 0.13,
        size.height * 0.79,
        size.width * 0.23,
        size.height * 0.91,
        size.width * 0.34,
        size.height,
      )
      ..lineTo(
        0,
        size.height,
      )
      ..close();

    canvas.drawPath(
      bottomPath,
      bottomPaint,
    );

    // --------------------------------------------------------
    // DECORATIVE CIRCLE
    // --------------------------------------------------------

    final circlePaint = Paint()
      ..color = AppColors.clay.withValues(alpha: 0.075)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawCircle(
      Offset(
        size.width * 0.91,
        size.height * 0.13,
      ),
      size.shortestSide * 0.075,
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(
      covariant _OrganicSurfacePainter oldDelegate,
      ) {
    return false;
  }
}
