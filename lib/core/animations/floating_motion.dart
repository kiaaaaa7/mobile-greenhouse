
import 'package:flutter/material.dart';

/// Reusable floating animation for the GREENTEA interface.
///
/// Features:
/// - Smooth floating movement
/// - Optional rotation
/// - Optional scale animation
/// - Optional opacity animation
/// - Repeating or one-shot animation
/// - Configurable duration and curve
/// - No external packages required
class FloatingMotion extends StatefulWidget {
  const FloatingMotion({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 3200),
    this.beginOffset = const Offset(0, 8),
    this.endOffset = const Offset(0, -8),
    this.beginRotation = -0.015,
    this.endRotation = 0.015,
    this.beginScale = 1,
    this.endScale = 1.015,
    this.beginOpacity = 1,
    this.endOpacity = 1,
    this.curve = Curves.easeInOutSine,
    this.alignment = Alignment.center,
    this.repeat = true,
    this.reverse = true,
    this.enabled = true,
  })  : assert(
  duration > Duration.zero,
  'Animation duration must be greater than zero.',
  ),
        assert(beginScale > 0 && endScale > 0),
        assert(beginOpacity >= 0 && beginOpacity <= 1),
        assert(endOpacity >= 0 && endOpacity <= 1);

  /// Widget that receives the floating animation.
  final Widget child;

  /// Duration of one animation cycle.
  final Duration duration;

  /// Initial translation offset.
  final Offset beginOffset;

  /// Final translation offset.
  final Offset endOffset;

  /// Initial rotation in radians.
  final double beginRotation;

  /// Final rotation in radians.
  final double endRotation;

  /// Initial scale factor.
  final double beginScale;

  /// Final scale factor.
  final double endScale;

  /// Initial opacity.
  final double beginOpacity;

  /// Final opacity.
  final double endOpacity;

  /// Animation curve.
  final Curve curve;

  /// Transform alignment.
  final AlignmentGeometry alignment;

  /// Whether the animation repeats.
  final bool repeat;

  /// Whether a repeating animation reverses direction.
  ///
  /// Only applies when repeat is true.
  final bool reverse;

  /// Enables or disables the animation.
  final bool enabled;

  @override
  State<FloatingMotion> createState() => _FloatingMotionState();
}

class _FloatingMotionState extends State<FloatingMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _startAnimation();
  }

  @override
  void didUpdateWidget(covariant FloatingMotion oldWidget) {
    super.didUpdateWidget(oldWidget);

    final durationChanged =
        oldWidget.duration != widget.duration;

    final animationModeChanged =
        oldWidget.enabled != widget.enabled ||
            oldWidget.repeat != widget.repeat ||
            oldWidget.reverse != widget.reverse;

    if (durationChanged) {
      _controller.duration = widget.duration;
    }

    if (animationModeChanged || durationChanged) {
      _startAnimation();
    }
  }

  void _startAnimation() {
    if (!widget.enabled) {
      _controller
        ..stop()
        ..value = 0;
      return;
    }

    if (widget.repeat) {
      _controller.repeat(
        reverse: widget.reverse,
        period: widget.duration,
      );
    } else {
      _controller.forward(from: 0);
    }
  }

  double _lerpDouble(
      double begin,
      double end,
      double progress,
      ) {
    return begin + (end - begin) * progress;
  }

  Offset _lerpOffset(
      Offset begin,
      Offset end,
      double progress,
      ) {
    return Offset(
      _lerpDouble(begin.dx, end.dx, progress),
      _lerpDouble(begin.dy, end.dy, progress),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final progress = widget.curve.transform(
          _controller.value,
        );

        final offset = _lerpOffset(
          widget.beginOffset,
          widget.endOffset,
          progress,
        );

        final rotation = _lerpDouble(
          widget.beginRotation,
          widget.endRotation,
          progress,
        );

        final scale = _lerpDouble(
          widget.beginScale,
          widget.endScale,
          progress,
        );

        final opacity = _lerpDouble(
          widget.beginOpacity,
          widget.endOpacity,
          progress,
        ).clamp(0.0, 1.0);

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: offset,
            child: Transform.rotate(
              angle: rotation,
              alignment: widget.alignment,
              child: Transform.scale(
                scale: scale,
                alignment: widget.alignment,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
