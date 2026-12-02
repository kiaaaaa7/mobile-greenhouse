import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class PageTitle extends StatelessWidget {
  const PageTitle({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: AppType.inter(
                    10,
                    weight: 700,
                    color: AppColors.leaf,
                    letterSpacing: 1.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
              ],
              Text(title, style: AppType.fraunces(27, color: AppColors.ink)),
              if (subtitle != null) ...[
                const SizedBox(height: 5),
                Text(
                  subtitle!,
                  style: AppType.inter(12, color: AppColors.mute, height: 1.35),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          Padding(padding: const EdgeInsets.only(bottom: 2), child: trailing!),
        ],
      ],
    );
  }
}
