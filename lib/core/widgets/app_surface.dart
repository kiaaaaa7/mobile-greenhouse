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
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final bool border;
  final bool clip;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final decorated = Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border
            ? Border.all(color: AppColors.line.withValues(alpha: 0.72))
            : null,
        boxShadow: color == AppColors.card
            ? const [AppColors.cardShadow]
            : null,
      ),
      child: clip
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius - 1),
              child: child,
            )
          : child,
    );
    return decorated;
  }
}
