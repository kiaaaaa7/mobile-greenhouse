import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'press_scale.dart';

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.filled = false,
    this.loading = false,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;
  final bool loading;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final foreground =
        color ??
        (enabled
            ? (filled ? AppColors.leafDark : AppColors.ink)
            : AppColors.mute.withValues(alpha: 0.6));
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: PressScale(
          onTap: enabled ? onPressed : null,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: filled ? AppColors.leafLight : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Center(
              child: loading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(icon, size: 20, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

class AppCloseButton extends StatelessWidget {
  const AppCloseButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      icon: Icons.close_rounded,
      tooltip: 'Tutup',
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}

/// Compact squared icon used inside cards. Decorative only.
class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.icon,
    this.color = AppColors.leafDark,
    this.background = AppColors.leafLight,
    this.size = 30,
    this.radius = AppRadius.control,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: size * 0.58, color: color),
    );
  }
}
