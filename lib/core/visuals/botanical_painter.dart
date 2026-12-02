
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// ============================================================
// BOTANICAL PAINTER
//
// Decorative botanical illustration for GREENTEA.
//
// Draws:
// - Curved organic stem
// - Alternating leaves
// - Main and secondary leaf veins
// - Soft gradients
// - Subtle shadows
// - Optional buds
//
// No external image assets required.
// ============================================================

class BotanicalPainter extends CustomPainter {
  const BotanicalPainter({
    this.color = AppColors.leaf,
    this.secondaryColor = AppColors.sage,
    this.highlightColor = AppColors.leafLight,
    this.opacity = 0.22,
    this.leafCount = 6,
    this.leafScale = 1,
    this.strokeWidth = 1.4,
    this.drawStem = true,
    this.drawVeins = true,
    this.drawBuds = false,
    this.mirror = false,
  });

  // ----------------------------------------------------------
  // COLORS
  // ----------------------------------------------------------

  final Color color;
  final Color secondaryColor;
  final Color highlightColor;

  // ----------------------------------------------------------
  // OPACITY
  // ----------------------------------------------------------

  final double opacity;

  // ----------------------------------------------------------
  // LEAF CONFIGURATION
  // ----------------------------------------------------------

  final int leafCount;
  final double leafScale;

  // ----------------------------------------------------------
  // LINE CONFIGURATION
  // ----------------------------------------------------------

  final double strokeWidth;

  // ----------------------------------------------------------
  // DISPLAY OPTIONS
  // ----------------------------------------------------------

  final bool drawStem;
  final bool drawVeins;
  final bool drawBuds;

  // Mirror the botanical illustration horizontally.
  final bool mirror;

  // ==========================================================
  // PAINT
  // ==========================================================

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty ||
        !size.width.isFinite ||
        !size.height.isFinite ||
        size.width <= 0 ||
        size.height <= 0) {
      return;
    }

    final safeOpacity = opacity
        .clamp(0.0, 1.0)
        .toDouble();

    final safeScale = leafScale.isFinite
        ? leafScale.clamp(0.1, 3.0).toDouble()
        : 1.0;

    final safeStrokeWidth = strokeWidth.isFinite
        ? strokeWidth.clamp(0.5, 8.0).toDouble()
        : 1.4;

    if (safeOpacity <= 0) return;

    // Keep drawing within the available canvas.
    canvas.save();

    canvas.clipRect(
      Offset.zero & size,
    );

    // --------------------------------------------------------
    // HORIZONTAL MIRROR
    // --------------------------------------------------------

    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    // --------------------------------------------------------
    // BRANCH GEOMETRY
    // --------------------------------------------------------

    final p0 = Offset(
      size.width * 0.055,
      size.height * 0.92,
    );

    final p1 = Offset(
      size.width * 0.27,
      size.height * 0.60,
    );

    final p2 = Offset(
      size.width * 0.65,
      size.height * 0.45,
    );

    final p3 = Offset(
      size.width * 0.95,
      size.height * 0.07,
    );

    final stemPath = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(
        p1.dx,
        p1.dy,
        p2.dx,
        p2.dy,
        p3.dx,
        p3.dy,
      );

    final shortestSide = math.min(
      size.width,
      size.height,
    );

    final baseLeafLength = shortestSide * 0.29 * safeScale;
    final baseLeafWidth = shortestSide * 0.105 * safeScale;

    // --------------------------------------------------------
    // MAIN STEM
    // --------------------------------------------------------

    if (drawStem) {
      _paintStem(
        canvas,
        stemPath,
        safeOpacity,
        safeStrokeWidth,
      );
    }

    // --------------------------------------------------------
    // LEAVES
    // --------------------------------------------------------

    final count = leafCount.clamp(1, 14);

    for (var index = 0; index < count; index++) {
      // Distribute leaves along the middle of the branch.
      final position = count == 1
          ? 0.5
          : (index + 1) / (count + 1);

      final t = 0.10 + position * 0.78;

      final point = _cubicPoint(
        p0,
        p1,
        p2,
        p3,
        t,
      );

      final tangent = _cubicTangent(
        p0,
        p1,
        p2,
        p3,
        t,
      );

      final tangentAngle = math.atan2(
        tangent.dy,
        tangent.dx,
      );

      // Alternate leaves on both sides of the stem.
      final side = index.isEven ? -1.0 : 1.0;

      final leafAngle = tangentAngle + side * 1.0;

      // Slight size variation creates a more natural branch.
      final sizeVariation = index.isEven ? 1.0 : 0.88;

      final leafLength =
          baseLeafLength * sizeVariation;

      final leafWidth =
          baseLeafWidth * sizeVariation;

      final leafColor = index.isEven
          ? color
          : secondaryColor;

      _paintLeaf(
        canvas,
        point,
        leafAngle,
        leafLength,
        leafWidth,
        leafColor,
        safeOpacity,
        safeStrokeWidth,
      );
    }

    // --------------------------------------------------------
    // OPTIONAL BUDS
    // --------------------------------------------------------

    if (drawBuds) {
      _paintBuds(
        canvas,
        p0,
        p1,
        p2,
        p3,
        safeOpacity,
      );
    }

    canvas.restore();
  }

  // ==========================================================
  // CUBIC BEZIER POINT
  // ==========================================================

  Offset _cubicPoint(
      Offset p0,
      Offset p1,
      Offset p2,
      Offset p3,
      double t,
      ) {
    final u = 1 - t;

    final uu = u * u;
    final tt = t * t;

    final uuu = uu * u;
    final ttt = tt * t;

    return Offset(
      uuu * p0.dx +
          3 * uu * t * p1.dx +
          3 * u * tt * p2.dx +
          ttt * p3.dx,
      uuu * p0.dy +
          3 * uu * t * p1.dy +
          3 * u * tt * p2.dy +
          ttt * p3.dy,
    );
  }

  // ==========================================================
  // CUBIC BEZIER TANGENT
  // ==========================================================

  Offset _cubicTangent(
      Offset p0,
      Offset p1,
      Offset p2,
      Offset p3,
      double t,
      ) {
    final u = 1 - t;

    return Offset(
      3 * u * u * (p1.dx - p0.dx) +
          6 * u * t * (p2.dx - p1.dx) +
          3 * t * t * (p3.dx - p2.dx),
      3 * u * u * (p1.dy - p0.dy) +
          6 * u * t * (p2.dy - p1.dy) +
          3 * t * t * (p3.dy - p2.dy),
    );
  }

  // ==========================================================
  // PAINT MAIN STEM
  // ==========================================================

  void _paintStem(
      Canvas canvas,
      Path path,
      double opacity,
      double lineWidth,
      ) {
    // Soft stem shadow.
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(
          alpha: opacity * 0.12,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineWidth + 2
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          2,
        ),
    );

    // Main stem.
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(
          alpha: opacity * 0.85,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Thin central highlight.
    canvas.drawPath(
      path,
      Paint()
        ..color = highlightColor.withValues(
          alpha: opacity * 0.32,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(
          0.5,
          lineWidth * 0.35,
        )
        ..strokeCap = StrokeCap.round,
    );
  }

  // ==========================================================
  // PAINT ONE LEAF
  // ==========================================================

  void _paintLeaf(
      Canvas canvas,
      Offset base,
      double angle,
      double length,
      double leafWidth,
      Color leafColor,
      double opacity,
      double lineWidth,
      ) {
    if (length <= 0 || leafWidth <= 0) return;

    canvas.save();

    canvas.translate(
      base.dx,
      base.dy,
    );

    canvas.rotate(angle);

    final leafRect = Rect.fromLTWH(
      0,
      -leafWidth,
      length,
      leafWidth * 2,
    );

    // --------------------------------------------------------
    // LEAF SILHOUETTE
    // --------------------------------------------------------

    final leafPath = Path()
      ..moveTo(0, 0)
      ..cubicTo(
        length * 0.14,
        -leafWidth * 0.38,
        length * 0.54,
        -leafWidth * 1.02,
        length,
        0,
      )
      ..cubicTo(
        length * 0.70,
        leafWidth * 0.85,
        length * 0.25,
        leafWidth * 0.35,
        0,
        0,
      )
      ..close();

    // --------------------------------------------------------
    // LEAF SHADOW
    // --------------------------------------------------------

    canvas.drawShadow(
      leafPath,
      Colors.black.withValues(
        alpha: opacity * 0.15,
      ),
      1.5,
      false,
    );

    // --------------------------------------------------------
    // LEAF GRADIENT
    // --------------------------------------------------------

    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        highlightColor.withValues(alpha: opacity),
        leafColor.withValues(alpha: opacity * 0.92),
        secondaryColor.withValues(alpha: opacity * 0.90),
      ],
    );

    canvas.drawPath(
      leafPath,
      Paint()
        ..shader = gradient.createShader(leafRect)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    // --------------------------------------------------------
    // LEAF OUTLINE
    // --------------------------------------------------------

    canvas.drawPath(
      leafPath,
      Paint()
        ..color = leafColor.withValues(
          alpha: opacity * 0.65,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(
          0.55,
          lineWidth * 0.55,
        )
        ..strokeJoin = StrokeJoin.round,
    );

    // --------------------------------------------------------
    // LEAF HIGHLIGHT
    // --------------------------------------------------------

    final highlightPath = Path()
      ..moveTo(
        length * 0.12,
        -leafWidth * 0.12,
      )
      ..quadraticBezierTo(
        length * 0.50,
        -leafWidth * 0.65,
        length * 0.86,
        -leafWidth * 0.10,
      );

    canvas.drawPath(
      highlightPath,
      Paint()
        ..color = Colors.white.withValues(
          alpha: opacity * 0.32,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(
          0.45,
          lineWidth * 0.45,
        )
        ..strokeCap = StrokeCap.round,
    );

    // --------------------------------------------------------
    // LEAF VEINS
    // --------------------------------------------------------

    if (drawVeins) {
      _paintLeafVeins(
        canvas,
        length,
        leafWidth,
        leafColor,
        opacity,
        lineWidth,
      );
    }

    canvas.restore();
  }

  // ==========================================================
  // PAINT LEAF VEINS
  // ==========================================================

  void _paintLeafVeins(
      Canvas canvas,
      double length,
      double leafWidth,
      Color leafColor,
      double opacity,
      double lineWidth,
      ) {
    final veinPaint = Paint()
      ..color = leafColor.withValues(
        alpha: opacity * 0.60,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(
        0.45,
        lineWidth * 0.42,
      )
      ..strokeCap = StrokeCap.round;

    // --------------------------------------------------------
    // CENTRAL VEIN
    // --------------------------------------------------------

    final centralVein = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(
        length * 0.50,
        leafWidth * 0.015,
        length * 0.96,
        0,
      );

    canvas.drawPath(
      centralVein,
      veinPaint,
    );

    // --------------------------------------------------------
    // SIDE VEINS
    // --------------------------------------------------------

    const positions = [
      0.27,
      0.44,
      0.61,
      0.76,
    ];

    for (final position in positions) {
      final startX = length * position;

      final spread = leafWidth *
          math.sin(position * math.pi) *
          0.55;

      final endX = startX + length * 0.13;

      final upperVein = Path()
        ..moveTo(startX, 0)
        ..quadraticBezierTo(
          startX + length * 0.045,
          -spread * 0.60,
          endX,
          -spread,
        );

      final lowerVein = Path()
        ..moveTo(startX, 0)
        ..quadraticBezierTo(
          startX + length * 0.045,
          spread * 0.60,
          endX,
          spread,
        );

      canvas.drawPath(
        upperVein,
        veinPaint,
      );

      canvas.drawPath(
        lowerVein,
        veinPaint,
      );
    }
  }

  // ==========================================================
  // PAINT SMALL BUDS
  // ==========================================================

  void _paintBuds(
      Canvas canvas,
      Offset p0,
      Offset p1,
      Offset p2,
      Offset p3,
      double opacity,
      ) {
    const positions = [
      0.28,
      0.54,
      0.82,
    ];

    for (var index = 0; index < positions.length; index++) {
      final point = _cubicPoint(
        p0,
        p1,
        p2,
        p3,
        positions[index],
      );

      final tangent = _cubicTangent(
        p0,
        p1,
        p2,
        p3,
        positions[index],
      );

      final angle = math.atan2(
        tangent.dy,
        tangent.dx,
      );

      final normalAngle = angle + math.pi / 2;

      final offset = Offset(
        math.cos(normalAngle),
        math.sin(normalAngle),
      );

      final center = point + offset * 4;

      // Outer bud.
      canvas.drawCircle(
        center,
        3.2,
        Paint()
          ..color = secondaryColor.withValues(
            alpha: opacity * 0.85,
          ),
      );

      // Inner highlight.
      canvas.drawCircle(
        center.translate(-0.8, -0.8),
        1.1,
        Paint()
          ..color = highlightColor.withValues(
            alpha: opacity * 0.80,
          ),
      );
    }
  }

  // ==========================================================
  // REPAINT CONDITION
  // ==========================================================

  @override
  bool shouldRepaint(
      covariant BotanicalPainter oldDelegate,
      ) {
    return oldDelegate.color != color ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.opacity != opacity ||
        oldDelegate.leafCount != leafCount ||
        oldDelegate.leafScale != leafScale ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.drawStem != drawStem ||
        oldDelegate.drawVeins != drawVeins ||
        oldDelegate.drawBuds != drawBuds ||
        oldDelegate.mirror != mirror;
  }
}
