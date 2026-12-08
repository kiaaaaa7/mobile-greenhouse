import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadius.card,
    this.color = AppColors.card,
    this.border = true,
    this.clip = false,
    this.height,
    this.width,
    this.margin,
    this.gradient,
    this.borderColor,
    this.borderWidth = 1,
    this.shadow = true,
    this.elevation = 1,
    this.glass = false,
    this.organicAccent = false,
    this.blur = 12,
    this.alignment,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final bool border;
  final bool clip;
  final double? height;
  final double? width;
  final EdgeInsetsGeometry? margin;
  final AlignmentGeometry? alignment;
  final Gradient? gradient;
  final bool glass;
  final double blur;
  final Color? borderColor;
  final double borderWidth;
  final bool shadow;
  final double elevation;
  final bool organicAccent;

  List<BoxShadow>? _shadows() {
    if (!shadow || elevation <= 0) {
      return null;
    }

    final level = elevation.clamp(0.0, 2.0).toDouble();

    return [
      BoxShadow(
        color: const Color(0x0A0F172A),
        blurRadius: 8 * level,
        offset: Offset(0, 2 * level),
      ),
    ];
  }

  Border? _borderDecoration() {
    if (!border) return null;

    return Border.all(
      color: borderColor ?? AppColors.line,
      width: borderWidth,
    );
  }

  Widget _buildContent() {
    Widget content = Padding(
      padding: padding,
      child: child,
    );

    if (glass) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: content,
        ),
      );
    } else if (clip) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(
          radius - 1 > 0 ? radius - 1 : radius,
        ),
        child: content,
      );
    }

    return content;
  }

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: gradient == null ? color : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: _borderDecoration(),
      boxShadow: _shadows(),
    );

    return Container(
      width: width,
      height: height,
      margin: margin,
      alignment: alignment,
      decoration: decoration,
      child: _buildContent(),
    );
  }
}
