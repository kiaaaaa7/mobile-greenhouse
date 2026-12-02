
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Creates soft ambient lighting behind a widget.
///
/// Features:
/// - Two independent radial glow layers
/// - Custom glow colors and positions
/// - Adjustable glow radius and opacity
/// - Lightweight CustomPainter implementation
/// - No external image assets required
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({
    super.key,
    required this.child,
    this.color,
    this.secondaryColor,
    this.glowAlignment = Alignment.topRight,
    this.secondaryAlignment = Alignment.bottomLeft,
    this.glowRadius = 0.85,
    this.secondaryRadius = 0.65,
    this.opacity = 0.22,
    this.secondaryOpacity = 0.12,
    this.enabled = true,
  })  : assert(glowRadius > 0),
        assert(secondaryRadius > 0),
        assert(opacity >= 0 && opacity <= 1),
        assert(secondaryOpacity >= 0 && secondaryOpacity <= 1);

  /// Widget displayed above the ambient background.
  final Widget child;

  /// Main glow color.
  final Color? color;

  /// Secondary glow color.
  final Color? secondaryColor;

  /// Position of the primary glow.
  final Alignment glowAlignment;

  /// Position of the secondary glow.
  final Alignment secondaryAlignment;

  /// Primary glow radius relative to the longest side.
  final double glowRadius;

  /// Secondary glow radius relative to the longest side.
  final double secondaryRadius;

  /// Primary glow opacity.
  final double opacity;

  /// Secondary glow opacity.
  final double secondaryOpacity;

  /// Enables or disables ambient lighting.
  final bool enabled;

  Color get _primaryColor => color ?? AppColors.leaf;

  Color get _secondaryColor => secondaryColor ?? AppColors.sage;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: enabled
          ? _AmbientGlowPainter(
        color: _primaryColor,
        secondaryColor: _secondaryColor,
        glowAlignment: glowAlignment,
        secondaryAlignment: secondaryAlignment,
        glowRadius: glowRadius,
        secondaryRadius: secondaryRadius,
        opacity: opacity,
        secondaryOpacity: secondaryOpacity,
      )
          : null,
      child: child,
    );
  }
}

class _AmbientGlowPainter extends CustomPainter {
  const _AmbientGlowPainter({
    required this.color,
    required this.secondaryColor,
    required this.glowAlignment,
    required this.secondaryAlignment,
    required this.glowRadius,
    required this.secondaryRadius,
    required this.opacity,
    required this.secondaryOpacity,
  });

  final Color color;
  final Color secondaryColor;
  final Alignment glowAlignment;
  final Alignment secondaryAlignment;
  final double glowRadius;
  final double secondaryRadius;
  final double opacity;
  final double secondaryOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final longestSide = size.longestSide;

    _drawGlow(
      canvas: canvas,
      size: size,
      color: color,
      alignment: glowAlignment,
      radius: longestSide * glowRadius,
      opacity: opacity,
    );

    _drawGlow(
      canvas: canvas,
      size: size,
      color: secondaryColor,
      alignment: secondaryAlignment,
      radius: longestSide * secondaryRadius,
      opacity: secondaryOpacity,
    );
  }

  void _drawGlow({
    required Canvas canvas,
    required Size size,
    required Color color,
    required Alignment alignment,
    required double radius,
    required double opacity,
  }) {
    if (opacity <= 0 || radius <= 0) return;

    final center = alignment.alongSize(size);

    final rect = Rect.fromCircle(
      center: center,
      radius: radius,
    );

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: opacity),
          color.withValues(alpha: opacity * 0.48),
          color.withValues(alpha: opacity * 0.14),
          color.withValues(alpha: 0),
        ],
        stops: const [
          0.0,
          0.38,
          0.72,
          1.0,
        ],
      ).createShader(rect);

    canvas.drawCircle(
      center,
      radius,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientGlowPainter oldDelegate) {
    return color != oldDelegate.color ||
        secondaryColor != oldDelegate.secondaryColor ||
        glowAlignment != oldDelegate.glowAlignment ||
        secondaryAlignment != oldDelegate.secondaryAlignment ||
        glowRadius != oldDelegate.glowRadius ||
        secondaryRadius != oldDelegate.secondaryRadius ||
        opacity != oldDelegate.opacity ||
        secondaryOpacity != oldDelegate.secondaryOpacity;
  }
}
