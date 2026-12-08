import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import 'press_scale.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.caption,
    this.action,
    this.actionLabel,
  });

  final String title;
  final String? caption;
  final VoidCallback? action;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final showAction = action != null && actionLabel != null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.section(
                  size: 20,
                  color: AppColors.ink,
                ),
              ),
              if (caption != null) ...[
                const SizedBox(height: 3),
                Text(
                  caption!,
                  style: AppType.caption(
                    size: 12,
                    color: AppColors.mute,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showAction) ...[
          const SizedBox(width: 10),
          PressScale(
            onTap: action!,
            haptic: false,
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Text(
                actionLabel!,
                style: AppType.inter(
                  12,
                  weight: 600,
                  color: AppColors.textOnDark,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
