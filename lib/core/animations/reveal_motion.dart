
import 'dart:async';

import 'package:flutter/material.dart';

/// Reusable reveal entrance animation for the GREENTEA interface.
///
/// Features:
/// - Fade-in animation
/// - Slide-in animation
/// - Scale animation
/// - Optional rotation
/// - Configurable duration and delay
/// - Custom animation curve
/// - Completion callback
/// - No external packages required
class RevealMotion extends StatefulWidget {
  const RevealMotion({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 750),
    this.delay = Duration.zero,
    this.beginOffset = const Offset(0, 20),
    this.endOffset = Offset.zero,
    this.beginScale = 0.94,
    this.endScale = 1,
    this.beginOpacity = 0,
    this.endOpacity = 1,
    this.beginRotation = 0,
    this.endRotation = 0,
    this.curve = Curves.easeOutCubic,
    this.alignment = Alignment.center,
    this.enabled = true,
    this.onCompleted,
  })  : assert(
  duration > Duration.zero,
  'Animation duration must be greater than zero.',
  ),
        assert(
        delay >= Duration.zero,
        'Animation delay must not be negative.',
        ),
        assert(
        beginScale > 0 && endScale > 0,
        'Scale values must be greater than zero.',
        ),
        assert(
        beginOpacity >= 0 && beginOpacity <= 1,
        'beginOpacity must be between 0 and 1.',
        ),
        assert(
        endOpacity >= 0 && endOpacity <= 1,
        'endOpacity must be between 0 and 1.',
        );

  /// Widget that receives the entrance animation.
  final Widget child;

  /// Duration of the entrance animation.
  final Duration duration;

  /// Delay before the animation begins.
  final Duration delay;

  /// Initial translation offset.
  final Offset beginOffset;

  /// Final translation offset.
  final Offset endOffset;

  /// Initial scale factor.
  final double beginScale;

  /// Final scale factor.
  final double endScale;

  /// Initial opacity.
  final double beginOpacity;

  /// Final opacity.
  final double endOpacity;

  /// Initial rotation in radians.
  final double beginRotation;

  /// Final rotation in radians.
  final double endRotation;

  /// Animation curve.
  final Curve curve;

  /// Alignment used by scale and rotation transformations.
  final AlignmentGeometry alignment;

  /// Enables or disables the animation.
  final bool enabled;

  /// Called when the entrance animation completes.
  final VoidCallback? onCompleted;

  @override
  State<RevealMotion> createState() => _RevealMotionState();
}

class _RevealMotionState extends State<RevealMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.enabled ? 0 : 1,
    );

    _controller.addStatusListener(_handleAnimationStatus);

    if (widget.enabled) {
      _startReveal();
    }
  }

  @override
  void didUpdateWidget(covariant RevealMotion oldWidget) {
    super.didUpdateWidget(oldWidget);

    final durationChanged =
        oldWidget.duration != widget.duration;

    final delayChanged =
        oldWidget.delay != widget.delay;

    final enabledChanged =
        oldWidget.enabled != widget.enabled;

    if (durationChanged) {
      _controller.duration = widget.duration;
    }

    if (enabledChanged && !widget.enabled) {
      _cancelReveal();

      _controller.value = 1;
      return;
    }

    if (widget.enabled &&
        (enabledChanged || durationChanged || delayChanged)) {
      _startReveal();
    }
  }

  void _startReveal() {
    _delayTimer?.cancel();
    _delayTimer = null;

    _controller.stop();
    _controller.value = 0;

    if (widget.delay == Duration.zero) {
      _controller.forward();
      return;
    }

    _delayTimer = Timer(
      widget.delay,
          () {
        if (!mounted || !widget.enabled) return;

        _delayTimer = null;
        _controller.forward();
      },
    );
  }

  void _cancelReveal() {
    _delayTimer?.cancel();
    _delayTimer = null;
    _controller.stop();
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onCompleted?.call();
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

        final scale = _lerpDouble(
          widget.beginScale,
          widget.endScale,
          progress,
        );

        final rotation = _lerpDouble(
          widget.beginRotation,
          widget.endRotation,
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
    _delayTimer?.cancel();

    _controller
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();

    super.dispose();
  }
}
