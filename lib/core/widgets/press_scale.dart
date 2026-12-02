import 'package:flutter/material.dart';

import '../haptics.dart';
import '../motion.dart';

/// Scale-on-press wrapper for cards and custom controls. The Material splash is
/// disabled app-wide, so this is the only press feedback they get.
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

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null || widget.onLongPress != null;
    if (!interactive) return widget.child;

    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) tapHaptic();
                widget.onTap!();
              },
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                if (widget.haptic) tapHaptic();
                widget.onLongPress!();
              },
        child: AnimatedScale(
          scale: _pressed ? AppMotion.pressScale(context) : 1,
          duration: AppMotion.duration(context, AppMotion.press),
          curve: AppMotion.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
