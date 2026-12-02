
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum ChipTone {
  success,
  warning,
  danger,
  info,
  neutral,
  demo,
}

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = ChipTone.neutral,
    this.icon,
    this.dense = false,
  });

  final String label;
  final ChipTone tone;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      ChipTone.success => (
      AppColors.successSoft,
      AppColors.success,
      ),
      ChipTone.warning => (
      AppColors.warningSoft,
      AppColors.warning,
      ),
      ChipTone.danger => (
      AppColors.dangerSoft,
      AppColors.danger,
      ),
      ChipTone.info => (
      AppColors.infoSoft,
      AppColors.info,
      ),
      ChipTone.demo => (
      AppColors.warningSoft,
      AppColors.clay,
      ),
      ChipTone.neutral => (
      AppColors.skeleton,
      AppColors.mute,
      ),
    };

    final verticalPadding = dense ? 3.0 : 4.5;
    final horizontalPadding = dense ? 7.0 : 9.0;
    final iconSize = dense ? 11.0 : 13.0;
    final fontSize = dense ? 10.5 : 11.5;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.chip),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(background, Colors.white, 0.28)!,
            background,
          ],
        ),
        border: Border.all(
          color: foreground.withValues(alpha: 0.16),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: foreground.withValues(alpha: 0.055),
            blurRadius: dense ? 4 : 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Container(
              width: dense ? 16 : 19,
              height: dense ? 16 : 19,
              decoration: BoxDecoration(
                color: foreground.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: iconSize,
                color: foreground,
              ),
            ),
            SizedBox(width: dense ? 4 : 5),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: fontSize,
              height: 1.2,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
