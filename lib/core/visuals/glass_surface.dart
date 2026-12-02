
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A reusable glassmorphism surface for the GREENTEA interface.
///
/// Features:
/// - Backdrop blur
/// - Translucent background
/// - Optional gradient
/// - Soft border and shadow
/// - Custom radius, padding, margin, width, and height
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.width,
    this.height,
    this.alignment,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(28),
    ),
    this.backgroundColor,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1,
    this.blurSigma = 16,
    this.shadows,
    this.clipBehavior = Clip.antiAlias,
  }) : assert(
  blurSigma >= 0,
  'blurSigma must not be negative.',
  ),
        assert(
        borderWidth >= 0,
        'borderWidth must not be negative.',
        );

  /// Main content displayed inside the glass surface.
  final Widget child;

  /// Inner spacing.
  final EdgeInsetsGeometry padding;

  /// Outer spacing.
  final EdgeInsetsGeometry margin;

  /// Optional fixed width.
  final double? width;

  /// Optional fixed height.
  final double? height;

  /// Alignment of the child.
  final AlignmentGeometry? alignment;

  /// Corner radius.
  final BorderRadiusGeometry borderRadius;

  /// Background color when no gradient is provided.
  final Color? backgroundColor;

  /// Optional background gradient.
  ///
  /// When supplied, this takes precedence over backgroundColor.
  final Gradient? gradient;

  /// Border color.
  final Color? borderColor;

  /// Border thickness.
  final double borderWidth;

  /// Backdrop blur intensity.
  final double blurSigma;

  /// Optional custom shadows.
  final List<BoxShadow>? shadows;

  /// Clipping behavior for the glass content.
  final Clip clipBehavior;

  List<BoxShadow> get _defaultShadows => [
    BoxShadow(
      color: AppColors.forestDeep.withValues(alpha: 0.07),
      blurRadius: 28,
      spreadRadius: -4,
      offset: const Offset(0, 12),
    ),
    BoxShadow(
      color: Colors.white.withValues(alpha: 0.35),
      blurRadius: 8,
      spreadRadius: -2,
      offset: const Offset(0, -2),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius;

    final decoration = BoxDecoration(
      color: gradient == null
          ? (backgroundColor ??
          AppColors.card.withValues(alpha: 0.72))
          : null,
      gradient: gradient,
      borderRadius: radius,
      border: borderWidth > 0
          ? Border.all(
        color: borderColor ??
            Colors.white.withValues(alpha: 0.55),
        width: borderWidth,
      )
          : null,
    );

    Widget glassContent = DecoratedBox(
      decoration: decoration,
      child: Container(
        width: width,
        height: height,
        alignment: alignment,
        padding: padding,
        child: child,
      ),
    );

    if (blurSigma > 0) {
      glassContent = BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: blurSigma,
          sigmaY: blurSigma,
        ),
        child: glassContent,
      );
    }

    glassContent = ClipRRect(
      borderRadius: radius,
      clipBehavior: clipBehavior,
      child: glassContent,
    );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: shadows ?? _defaultShadows,
      ),
      child: glassContent,
    );
  }
}
