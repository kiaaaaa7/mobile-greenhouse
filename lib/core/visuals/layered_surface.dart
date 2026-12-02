
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A layered decorative surface for the GREENTEA interface.
///
/// Features:
/// - Solid or gradient background
/// - Decorative radial color layers
/// - Soft top highlight
/// - Optional border
/// - Adjustable shadow depth
/// - Custom padding, margin, size, and alignment
class LayeredSurface extends StatelessWidget {
  const LayeredSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin = EdgeInsets.zero,
    this.width,
    this.height,
    this.alignment = Alignment.topLeft,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(28),
    ),
    this.backgroundColor,
    this.gradient,
    this.accentColor,
    this.secondaryAccentColor,
    this.borderColor,
    this.borderWidth = 1,
    this.elevation = 12,
    this.showDecorativeLayers = true,
    this.showTopHighlight = true,
    this.shadows,
    this.clipBehavior = Clip.antiAlias,
  })  : assert(elevation >= 0, 'elevation must not be negative.'),
        assert(borderWidth >= 0, 'borderWidth must not be negative.');

  /// Content displayed inside the surface.
  final Widget child;

  /// Inner spacing.
  final EdgeInsetsGeometry padding;

  /// Outer spacing.
  final EdgeInsetsGeometry margin;

  /// Optional fixed width.
  final double? width;

  /// Optional fixed height.
  final double? height;

  /// Content alignment.
  final AlignmentGeometry alignment;

  /// Surface corner radius.
  final BorderRadiusGeometry borderRadius;

  /// Background color when gradient is not provided.
  final Color? backgroundColor;

  /// Optional background gradient.
  final Gradient? gradient;

  /// Primary decorative accent.
  final Color? accentColor;

  /// Secondary decorative accent.
  final Color? secondaryAccentColor;

  /// Optional border color.
  final Color? borderColor;

  /// Border thickness.
  final double borderWidth;

  /// Controls the surface shadow intensity.
  final double elevation;

  /// Whether decorative color layers are displayed.
  final bool showDecorativeLayers;

  /// Whether the top highlight is displayed.
  final bool showTopHighlight;

  /// Optional custom shadows.
  final List<BoxShadow>? shadows;

  /// Content clipping behavior.
  final Clip clipBehavior;

  Color get _background =>
      backgroundColor ?? AppColors.card;

  Color get _accent =>
      accentColor ?? AppColors.leaf;

  Color get _secondaryAccent =>
      secondaryAccentColor ?? AppColors.sage;

  List<BoxShadow> get _defaultShadows {
    if (elevation == 0) {
      return const [];
    }

    return [
      BoxShadow(
        color: AppColors.forestDeep.withValues(alpha: 0.08),
        blurRadius: elevation * 2.2,
        spreadRadius: -elevation * 0.35,
        offset: Offset(0, elevation),
      ),
      BoxShadow(
        color: _accent.withValues(alpha: 0.045),
        blurRadius: elevation * 1.5,
        spreadRadius: -elevation * 0.5,
        offset: Offset(0, elevation * 0.4),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius;

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows ?? _defaultShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        clipBehavior: clipBehavior,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: gradient == null ? _background : null,
            gradient: gradient,
          ),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: borderWidth > 0
                  ? Border.all(
                color: borderColor ??
                    Colors.white.withValues(alpha: 0.55),
                width: borderWidth,
              )
                  : null,
            ),
            child: Stack(
              children: [
                if (showDecorativeLayers) ...[
                  _buildPrimaryGlow(),
                  _buildSecondaryGlow(),
                  _buildAccentShape(),
                ],
                if (showTopHighlight)
                  _buildTopHighlight(),
                Align(
                  alignment: alignment,
                  child: Padding(
                    padding: padding,
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryGlow() {
    return Positioned(
      top: -65,
      right: -55,
      width: 210,
      height: 210,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                _accent.withValues(alpha: 0.20),
                _accent.withValues(alpha: 0.09),
                _accent.withValues(alpha: 0),
              ],
              stops: const [0, 0.48, 1],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecondaryGlow() {
    return Positioned(
      bottom: -85,
      left: -65,
      width: 220,
      height: 220,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                _secondaryAccent.withValues(alpha: 0.16),
                _secondaryAccent.withValues(alpha: 0.06),
                _secondaryAccent.withValues(alpha: 0),
              ],
              stops: const [0, 0.52, 1],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAccentShape() {
    return Positioned(
      top: 0,
      right: 34,
      width: 72,
      height: 140,
      child: IgnorePointer(
        child: Transform.rotate(
          angle: 0.48,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(80),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _accent.withValues(alpha: 0.065),
                  _accent.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHighlight() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 1,
      child: IgnorePointer(
        child: ColoredBox(
          color: Colors.white.withValues(alpha: 0.72),
        ),
      ),
    );
  }
}
