
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'press_scale.dart';

// ============================================================
// APP ICON BUTTON SHAPE
// ============================================================

enum AppIconButtonShape {
  organic,
  circle,
  capsule,
}

// ============================================================
// APP ICON BUTTON
// ============================================================

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.filled = false,
    this.loading = false,
    this.color,
    this.size = 46,
    this.iconSize = 21,
    this.shape = AppIconButtonShape.organic,
    this.backgroundColor,
    this.borderColor,
    this.showShadow = true,
  });

  // ----------------------------------------------------------
  // BASIC PROPERTIES
  // ----------------------------------------------------------

  final IconData icon;

  final String tooltip;

  final VoidCallback? onPressed;

  final bool filled;

  final bool loading;

  // Icon foreground color.
  final Color? color;

  // ----------------------------------------------------------
  // SIZE
  // ----------------------------------------------------------

  final double size;

  final double iconSize;

  // ----------------------------------------------------------
  // SHAPE
  // ----------------------------------------------------------

  final AppIconButtonShape shape;

  // ----------------------------------------------------------
  // CUSTOM COLORS
  // ----------------------------------------------------------

  final Color? backgroundColor;

  final Color? borderColor;

  // ----------------------------------------------------------
  // EFFECTS
  // ----------------------------------------------------------

  final bool showShadow;

  // ==========================================================
  // BUTTON ENABLED
  // ==========================================================

  bool get _enabled => onPressed != null && !loading;

  // ==========================================================
  // FOREGROUND COLOR
  // ==========================================================

  Color get _foreground {
    if (color != null) return color!;

    if (!_enabled) {
      return AppColors.mute.withValues(alpha: 0.5);
    }

    return filled
        ? AppColors.forestDeep
        : AppColors.forest;
  }

  // ==========================================================
  // BACKGROUND COLOR
  // ==========================================================

  Color get _background {
    if (backgroundColor != null) {
      return backgroundColor!;
    }

    return filled
        ? AppColors.sage
        : AppColors.glassWhite.withValues(alpha: 0.82);
  }

  // ==========================================================
  // SHAPE BORDER RADIUS
  // ==========================================================

  BorderRadiusGeometry get _borderRadius {
    switch (shape) {
      case AppIconButtonShape.circle:
        return BorderRadius.circular(size / 2);

      case AppIconButtonShape.capsule:
        return BorderRadius.circular(size);

      case AppIconButtonShape.organic:
        return BorderRadius.only(
          topLeft: Radius.circular(size * 0.43),
          topRight: Radius.circular(size * 0.29),
          bottomRight: Radius.circular(size * 0.46),
          bottomLeft: Radius.circular(size * 0.31),
        );
    }
  }

  // ==========================================================
  // BACKGROUND GRADIENT
  // ==========================================================

  Gradient? get _gradient {
    if (backgroundColor != null) return null;

    if (filled) {
      return AppColors.sageGradient;
    }

    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.card.withValues(alpha: 0.94),
        AppColors.sageLight.withValues(alpha: 0.56),
      ],
    );
  }

  // ==========================================================
  // SHADOW
  // ==========================================================

  List<BoxShadow>? get _shadows {
    if (!showShadow || !_enabled) return null;

    return [
      BoxShadow(
        color: AppColors.forestDeep.withValues(
          alpha: filled ? 0.16 : 0.09,
        ),
        blurRadius: filled ? 13 : 9,
        offset: const Offset(0, 5),
      ),
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.72),
        blurRadius: 2,
        offset: const Offset(-1, -1),
      ),
    ];
  }

  // ==========================================================
  // BUILD
  // ==========================================================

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
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: _background,
              gradient: _gradient,
              borderRadius: _borderRadius,
              border: Border.all(
                color: borderColor ??
                    (filled
                        ? AppColors.pistachio
                        : Colors.white.withValues(alpha: 0.85)),
                width: 1.1,
              ),
              boxShadow: _shadows,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // ------------------------------------------------
                // TOP HIGHLIGHT
                // ------------------------------------------------

                Positioned(
                  top: 3,
                  left: size * 0.22,
                  right: size * 0.22,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: filled ? 0.55 : 0.78,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                // ------------------------------------------------
                // ICON OR LOADING
                // ------------------------------------------------

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: animation,
                        child: child,
                      ),
                    );
                  },
                  child: loading
                      ? SizedBox.square(
                    key: const ValueKey('loading'),
                    dimension: iconSize,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                      AlwaysStoppedAnimation<Color>(
                        foreground,
                      ),
                    ),
                  )
                      : Icon(
                    icon,
                    key: ValueKey(icon),
                    size: iconSize,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// APP CLOSE BUTTON
// ============================================================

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
      onPressed:
      onPressed ?? () => Navigator.of(context).maybePop(),
      color: color,
      shape: AppIconButtonShape.circle,
      size: 44,
      iconSize: 21,
    );
  }
}

// ============================================================
// APP ICON TILE
// ============================================================

/// Compact decorative icon used inside cards and summaries.
///
/// It uses an organic silhouette, layered surface, and
/// subtle dimensional shadow.
class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.icon,
    this.color = AppColors.leafDark,
    this.background = AppColors.leafLight,
    this.size = 30,
    this.radius = AppRadius.control,
    this.gradient,
    this.glass = false,
    this.circular = false,
    this.shadow = true,
  });

  // ----------------------------------------------------------
  // BASIC PROPERTIES
  // ----------------------------------------------------------

  final IconData icon;

  final Color color;

  final Color background;

  // ----------------------------------------------------------
  // SIZE AND SHAPE
  // ----------------------------------------------------------

  final double size;

  final double radius;

  final bool circular;

  // ----------------------------------------------------------
  // VISUAL OPTIONS
  // ----------------------------------------------------------

  final Gradient? gradient;

  final bool glass;

  final bool shadow;

  // ==========================================================
  // ORGANIC BORDER RADIUS
  // ==========================================================

  BorderRadiusGeometry get _borderRadius {
    if (circular) {
      return BorderRadius.circular(size / 2);
    }

    final r = radius.clamp(0.0, size / 2).toDouble();

    return BorderRadius.only(
      topLeft: Radius.circular(r * 0.72),
      topRight: Radius.circular(r),
      bottomRight: Radius.circular(r * 0.66),
      bottomLeft: Radius.circular(r * 1.08),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final effectiveGradient = gradient ??
        (glass
            ? LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.86),
            background.withValues(alpha: 0.72),
          ],
        )
            : null);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effectiveGradient == null ? background : null,
        gradient: effectiveGradient,
        borderRadius: _borderRadius,
        border: Border.all(
          color: Colors.white.withValues(
            alpha: glass ? 0.86 : 0.58,
          ),
          width: 0.9,
        ),
        boxShadow: shadow
            ? [
          BoxShadow(
            color: color.withValues(alpha: 0.13),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.45),
            blurRadius: 2,
            offset: const Offset(-1, -1),
          ),
        ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // --------------------------------------------------
          // SUBTLE TOP HIGHLIGHT
          // --------------------------------------------------

          Positioned(
            top: 2,
            left: size * 0.28,
            right: size * 0.28,
            child: Container(
              height: 1.5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // --------------------------------------------------
          // ICON
          // --------------------------------------------------

          Icon(
            icon,
            size: size * 0.56,
            color: color,
          ),
        ],
      ),
    );
  }
}
