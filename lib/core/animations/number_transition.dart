
import 'package:flutter/material.dart';

import '../format.dart';

/// Animated number transition for the GREENTEA interface.
///
/// Features:
/// - Smooth animated number changes
/// - Decimal precision support
/// - Thousand grouping through Fmt.number
/// - Custom prefix and suffix
/// - Custom number formatter
/// - Configurable duration and curve
/// - Completion callback
/// - No external packages required
class NumberTransition extends StatefulWidget {
  const NumberTransition({
    super.key,
    required this.value,
    this.decimals = 0,
    this.grouping = true,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.textAlign,
    this.textDirection,
    this.maxLines = 1,
    this.overflow = TextOverflow.clip,
    this.duration = const Duration(milliseconds: 850),
    this.curve = Curves.easeOutCubic,
    this.formatter,
    this.semanticLabel,
    this.enabled = true,
    this.onCompleted,
  })  : assert(decimals >= 0),
        assert(
        duration > Duration.zero,
        'Animation duration must be greater than zero.',
        ),
        assert(maxLines == null || maxLines > 0);

  /// Target numeric value.
  final double value;

  /// Number of decimal places.
  final int decimals;

  /// Whether thousands separators are displayed.
  final bool grouping;

  /// Text displayed before the number.
  ///
  /// Example: 'Rp '.
  final String prefix;

  /// Text displayed after the number.
  ///
  /// Example: ' °C', '%', or ' ppm'.
  final String suffix;

  /// Text style.
  final TextStyle? style;

  /// Text alignment.
  final TextAlign? textAlign;

  /// Text direction.
  final TextDirection? textDirection;

  /// Maximum number of lines.
  final int? maxLines;

  /// Text overflow behavior.
  final TextOverflow overflow;

  /// Duration of the number transition.
  final Duration duration;

  /// Animation curve.
  final Curve curve;

  /// Optional custom number formatter.
  ///
  /// Receives the animated numeric value and returns
  /// the formatted number without prefix or suffix.
  final String Function(double value)? formatter;

  /// Optional semantic label for accessibility.
  final String? semanticLabel;

  /// Enables or disables number animation.
  ///
  /// When false, the target value is displayed immediately.
  final bool enabled;

  /// Called when the number animation completes.
  final VoidCallback? onCompleted;

  @override
  State<NumberTransition> createState() =>
      _NumberTransitionState();
}

class _NumberTransitionState extends State<NumberTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late Tween<double> _tween;

  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1,
    );

    _controller.addStatusListener(_handleAnimationStatus);

    _tween = Tween<double>(
      begin: widget.value,
      end: widget.value,
    );

    _animation = _createAnimation();
  }

  Animation<double> _createAnimation() {
    return _tween.animate(
      CurvedAnimation(
        parent: _controller,
        curve: widget.curve,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant NumberTransition oldWidget) {
    super.didUpdateWidget(oldWidget);

    final valueChanged = oldWidget.value != widget.value;

    final durationChanged =
        oldWidget.duration != widget.duration;

    final curveChanged = oldWidget.curve != widget.curve;

    final enabledChanged = oldWidget.enabled != widget.enabled;

    if (!valueChanged &&
        !durationChanged &&
        !curveChanged &&
        !enabledChanged) {
      return;
    }

    final currentValue = oldWidget.enabled
        ? _animation.value
        : oldWidget.value;

    _controller.stop();

    _controller.duration = widget.duration;

    _tween = Tween<double>(
      begin: currentValue,
      end: widget.value,
    );

    _animation = _createAnimation();

    if (!widget.enabled) {
      _controller.value = 1;
      return;
    }

    _controller.forward(from: 0);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onCompleted?.call();
    }
  }

  String _formatNumber(double value) {
    final formattedNumber = widget.formatter?.call(value) ??
        Fmt.number(
          value,
          widget.decimals,
          grouping: widget.grouping,
        );

    return '${widget.prefix}$formattedNumber${widget.suffix}';
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return _buildText(widget.value);
    }

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return _buildText(_animation.value);
      },
    );
  }

  Widget _buildText(double value) {
    final displayedText = _formatNumber(value);

    return Semantics(
      label: widget.semanticLabel,
      value: _formatNumber(widget.value),
      child: ExcludeSemantics(
        child: Text(
          displayedText,
          style: widget.style,
          textAlign: widget.textAlign,
          textDirection: widget.textDirection,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
          softWrap: widget.maxLines != 1,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();

    super.dispose();
  }
}
