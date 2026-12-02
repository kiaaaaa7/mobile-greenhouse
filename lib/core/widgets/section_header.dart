import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppType.fraunces(21, color: AppColors.ink)),
              if (caption != null) ...[
                const SizedBox(height: 3),
                Text(
                  caption!,
                  style: AppType.inter(12, color: AppColors.mute, height: 1.35),
                ),
              ],
            ],
          ),
        ),
        if (action != null && actionLabel != null) ...[
          const SizedBox(width: 8),
          PressScale(
            onTap: action,
            haptic: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              child: Text(
                actionLabel!,
                style: AppType.inter(12.5, weight: 600, color: AppColors.leaf),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
