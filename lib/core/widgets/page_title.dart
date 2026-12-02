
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
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Botanical accent.
                    Transform.rotate(
                      angle: -0.45,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.leaf,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(8),
                            topRight: Radius.circular(2),
                            bottomRight: Radius.circular(8),
                            bottomLeft: Radius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        eyebrow!.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.inter(
                          10,
                          weight: 700,
                          color: AppColors.leaf,
                          letterSpacing: 1.5,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
              ],

              // Main page heading.
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.fraunces(
                  27,
                  color: AppColors.ink,
                ).copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.12,
                  letterSpacing: -0.45,
                ),
              ),

              if (subtitle != null) ...[
                const SizedBox(height: 7),
                Text(
                  subtitle!,
                  style: AppType.inter(
                    12,
                    color: AppColors.mute,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),

        // Optional trailing widget.
        if (trailing != null) ...[
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: trailing!,
          ),
        ],
      ],
    );
  }
}
