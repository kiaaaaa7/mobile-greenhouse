import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum ChipTone { success, warning, danger, info, neutral, demo }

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
      ChipTone.success => (AppColors.successSoft, AppColors.success),
      ChipTone.warning => (AppColors.warningSoft, AppColors.warning),
      ChipTone.danger => (AppColors.dangerSoft, AppColors.danger),
      ChipTone.info => (AppColors.infoSoft, AppColors.info),
      ChipTone.demo => (AppColors.warningSoft, AppColors.clay),
      ChipTone.neutral => (AppColors.skeleton, AppColors.mute),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 8,
        vertical: dense ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: dense ? 10.5 : 11.5,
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
