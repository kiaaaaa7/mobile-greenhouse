
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Organic page transition for the GREENTEA interface.
///
/// Features:
/// - Organic shape reveal
/// - Fade transition
/// - Slide transition
/// - Scale transition
/// - Optional rotation
/// - Custom transition curves
/// - Configurable transition duration
class OrganicPageTransition<T> extends PageRouteBuilder<T> {
  OrganicPageTransition({
    required Widget page,
    super.settings,
    Duration duration = const Duration(milliseconds: 850),
    Duration reverseDuration = const Duration(milliseconds: 700),
    Curve curve = Curves.easeInOutCubic,
    Curve reverseCurve = Curves.easeInOutCubic,
    bool organicReveal = true,
    bool fade = true,
    bool slide = true,
    bool scale = true,
    bool rotation = false,
    Offset beginOffset = const Offset(0, 0.035),
    double beginScale = 0.965,
    double beginRotation = -0.025,
    Alignment revealAlignment = Alignment.center,
    super.opaque = true,
    super.barrierDismissible = false,
    super.barrierColor,
    super.barrierLabel,
    super.maintainState = true,
    super.fullscreenDialog = false,
  })  : assert(duration > Duration.zero),
        assert(reverseDuration > Duration.zero),
        assert(beginScale > 0),
        super(
        transitionDuration: duration,
        reverseTransitionDuration: reverseDuration,
        pageBuilder: (
            context,
            animation,
            secondaryAnimation,
            ) {
          return page;
        },
        transitionsBuilder: (
            context,
            animation,
            secondaryAnimation,
            child,
            ) {
          return AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, animatedChild) {
              final rawProgress = animation.value.clamp(
                0.0,
                1.0,
              );

              final activeCurve =
              animation.status == AnimationStatus.reverse
                  ? reverseCurve
                  : curve;

              final progress = activeCurve
                  .transform(rawProgress)
                  .clamp(0.0, 1.0);

              Widget result = animatedChild!;

              if (fade) {
                result = Opacity(
                  opacity: progress,
                  child: result,
                );
              }

              if (rotation) {
                final angle =
                    beginRotation * (1.0 - progress);

                result = Transform.rotate(
                  angle: angle,
                  alignment: Alignment.center,
                  child: result,
                );
              }

              if (scale) {
                final scaleValue = beginScale +
                    (1.0 - beginScale) * progress;

                result = Transform.scale(
                  scale: scaleValue,
                  alignment: Alignment.center,
                  child: result,
                );
              }

              if (slide) {
                result = FractionalTranslation(
                  translation: Offset(
                    beginOffset.dx * (1.0 - progress),
                    beginOffset.dy * (1.0 - progress),
                  ),
                  child: result,
                );
              }

              if (organicReveal) {
                result = ClipPath(
                  clipBehavior: Clip.antiAlias,
                  clipper: _OrganicRevealClipper(
                    progress: progress,
                    alignment: revealAlignment,
                  ),
                  child: result,
                );
              }

              return result;
            },
          );
        },
      );
}

/// Creates the organic reveal shape used by the page transition.
class _OrganicRevealClipper extends CustomClipper<Path> {
  const _OrganicRevealClipper({
    required this.progress,
    required this.alignment,
  });

  final double progress;
  final Alignment alignment;

  @override
  Path getClip(Size size) {
    if (size.isEmpty || progress <= 0) {
      final center = alignment.alongSize(size);

      return Path()
        ..addRect(
          Rect.fromLTWH(
            center.dx,
            center.dy,
            0,
            0,
          ),
        );
    }

    if (progress >= 1) {
      return Path()
        ..addRect(
          Offset.zero & size,
        );
    }

    final center = alignment.alongSize(size);

    final diagonal = math.sqrt(
      size.width * size.width +
          size.height * size.height,
    );

    final radius = diagonal * 1.45 * progress;

    final radiusX = radius;
    final radiusY = radius * 0.88;

    final path = Path();

    path.moveTo(
      center.dx - radiusX * 0.48,
      center.dy - radiusY * 0.48,
    );

    path.cubicTo(
      center.dx - radiusX * 1.12,
      center.dy - radiusY * 1.22,
      center.dx + radiusX * 0.08,
      center.dy - radiusY * 1.24,
      center.dx + radiusX * 0.48,
      center.dy - radiusY * 0.58,
    );

    path.cubicTo(
      center.dx + radiusX * 1.18,
      center.dy - radiusY * 1.05,
      center.dx + radiusX * 1.22,
      center.dy + radiusY * 0.08,
      center.dx + radiusX * 0.56,
      center.dy + radiusY * 0.48,
    );

    path.cubicTo(
      center.dx + radiusX * 1.08,
      center.dy + radiusY * 1.18,
      center.dx - radiusX * 0.08,
      center.dy + radiusY * 1.22,
      center.dx - radiusX * 0.48,
      center.dy + radiusY * 0.58,
    );

    path.cubicTo(
      center.dx - radiusX * 1.16,
      center.dy + radiusY * 1.02,
      center.dx - radiusX * 1.24,
      center.dy - radiusY * 0.08,
      center.dx - radiusX * 0.48,
      center.dy - radiusY * 0.48,
    );

    path.close();

    return path;
  }

  @override
  bool shouldReclip(
      covariant _OrganicRevealClipper oldClipper,
      ) {
    return progress != oldClipper.progress ||
        alignment != oldClipper.alignment;
  }
}
