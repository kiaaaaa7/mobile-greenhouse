import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'press_scale.dart';

enum NoticeTone { error, warning, info, demo }

class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.title,
    required this.message,
    required this.tone,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String title;
  final String message;
  final NoticeTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (tone) {
      NoticeTone.error => (
        AppColors.dangerSoft,
        AppColors.danger,
        Icons.error_outline_rounded,
      ),
      NoticeTone.warning => (
        AppColors.warningSoft,
        AppColors.warning,
        Icons.schedule_rounded,
      ),
      NoticeTone.info => (
        AppColors.infoSoft,
        AppColors.info,
        Icons.info_outline_rounded,
      ),
      NoticeTone.demo => (
        AppColors.leafLight,
        AppColors.leafDark,
        Icons.science_outlined,
      ),
    };

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: foreground.withValues(alpha: 0.16)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 11, 6, 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 18, color: foreground),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.inter(
                    13,
                    weight: 650,
                    color: foreground,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppType.inter(
                    12,
                    color: foreground.withValues(alpha: 0.9),
                    height: 1.42,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 6),
                  PressScale(
                    onTap: onAction,
                    haptic: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        actionLabel!,
                        style: AppType.inter(
                          12.5,
                          weight: 650,
                          color: foreground,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              tooltip: 'Tutup peringatan',
              iconSize: 18,
              style: IconButton.styleFrom(
                minimumSize: const Size(40, 40),
                foregroundColor: foreground,
              ),
              icon: const Icon(Icons.close_rounded),
            )
          else
            const SizedBox(width: 6),
        ],
      ),
    );
  }
}
