import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'press_scale.dart';

enum AppIconButtonShape {
  organic,
  circle,
  capsule,
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.filled = false,
    this.loading = false,
    this.color,
    this.size = 44,
    this.iconSize = 20,
    this.shape = AppIconButtonShape.organic,
    this.backgroundColor,
    this.borderColor,
    this.showShadow = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;
  final bool loading;
  final Color? color;
  final double size;
  final double iconSize;
  final AppIconButtonShape shape;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool showShadow;

  bool get _enabled => onPressed != null && !loading;

  Color get _foreground {
    if (color != null) return color!;
    if (!_enabled) return AppColors.mute.withValues(alpha: 0.5);
    return filled ? AppColors.textOnDark : AppColors.inkSoft;
  }

  Color get _background {
    if (backgroundColor != null) return backgroundColor!;
    return filled ? AppColors.forest : AppColors.card;
  }

  BorderRadiusGeometry get _borderRadius {
    switch (shape) {
      case AppIconButtonShape.circle:
        return BorderRadius.circular(size / 2);
      case AppIconButtonShape.capsule:
        return BorderRadius.circular(size);
      case AppIconButtonShape.organic:
        return BorderRadius.circular(AppRadius.control);
    }
  }

  @override
  Widget build(BuildContext context) {
    final foreground = _foreground;

    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: _enabled,
        label: tooltip,
        child: PressScale(
          onTap: _enabled ? onPressed : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: _background,
              borderRadius: _borderRadius,
              border: Border.all(
                color: borderColor ??
                    (filled ? AppColors.forest : AppColors.line),
                width: 1,
              ),
              boxShadow: showShadow && _enabled
                  ? const [AppColors.cardShadow]
                  : null,
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: loading
                  ? SizedBox.square(
                      key: const ValueKey('loading'),
                      dimension: iconSize - 2,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(foreground),
                      ),
                    )
                  : Icon(
                      icon,
                      key: ValueKey(icon),
                      size: iconSize,
                      color: foreground,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppCloseButton extends StatelessWidget {
  const AppCloseButton({
    super.key,
    this.onPressed,
    this.color,
  });

  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      icon: Icons.close_rounded,
      tooltip: 'Tutup',
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      color: color,
      shape: AppIconButtonShape.circle,
      size: 44,
      iconSize: 20,
    );
  }
}

class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.icon,
    this.color = AppColors.leafDark,
    this.background = AppColors.leafLight,
    this.size = 36,
    this.radius = AppRadius.control,
    this.gradient,
    this.glass = false,
    this.circular = false,
    this.shadow = false,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double radius;
  final Gradient? gradient;
  final bool glass;
  final bool circular;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: gradient == null ? background : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(circular ? size / 2 : radius),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: size * 0.52,
        color: color,
      ),
    );
  }
}
