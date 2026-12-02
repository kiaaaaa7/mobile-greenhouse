
import 'package:flutter/material.dart';

import '../haptics.dart';
import '../motion.dart';

/// Scale-on-press wrapper for cards and custom controls.
///
/// Provides lightweight press feedback without relying on
/// Material splash effects.
///
/// Supports tap, long press, optional haptic feedback,
/// and reduced-motion preferences.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final bool haptic;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  bool get _interactive =>
      widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;

    setState(() {
      _pressed = value;
    });
  }

  void _handleTap() {
    if (widget.onTap == null) return;

    if (widget.haptic) {
      tapHaptic();
    }

    widget.onTap!();
  }

  void _handleLongPress() {
    if (widget.onLongPress == null) return;

    if (widget.haptic) {
      tapHaptic();
    }

    widget.onLongPress!();
  }

  @override
  Widget build(BuildContext context) {
    if (!_interactive) {
      return widget.child;
    }

    // Respect the app-wide motion preference.
    final motionScale = AppMotion.pressScale(context);

    // Use the widget's custom scale when press animation is enabled.
    final configuredScale = widget.scale.clamp(0.0, 1.0).toDouble();

    final targetScale = motionScale == 1.0
        ? 1.0
        : configuredScale;

    return Semantics(
      button: true,
      enabled: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,

        // Press feedback.
        onTapDown: (_) {
          _setPressed(true);
        },
        onTapUp: (_) {
          _setPressed(false);
        },
        onTapCancel: () {
          _setPressed(false);
        },

        // Tap action.
        onTap: widget.onTap == null ? null : _handleTap,

        // Long press action.
        onLongPress:
        widget.onLongPress == null ? null : _handleLongPress,

        child: AnimatedScale(
          scale: _pressed ? targetScale : 1.0,
          duration: AppMotion.duration(
            context,
            AppMotion.press,
          ),
          curve: AppMotion.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
