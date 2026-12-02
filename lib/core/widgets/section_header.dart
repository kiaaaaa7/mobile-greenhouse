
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
    final showAction = action != null && actionLabel != null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Section title with botanical accent.
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 4,
                    height: 21,
                    decoration: BoxDecoration(
                      color: AppColors.leaf,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(1),
                        topRight: Radius.circular(5),
                        bottomRight: Radius.circular(5),
                        bottomLeft: Radius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.fraunces(
                        21,
                        color: AppColors.ink,
                      ).copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.18,
                        letterSpacing: -0.25,
                      ),
                    ),
                  ),
                ],
              ),

              if (caption != null) ...[
                const SizedBox(height: 5),
                Padding(
                  padding: const EdgeInsets.only(left: 13),
                  child: Text(
                    caption!,
                    style: AppType.inter(
                      12,
                      color: AppColors.mute,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Optional action button.
        if (showAction) ...[
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 1),
            child: PressScale(
              onTap: action!,
              haptic: false,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: 34,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.leafLight.withValues(alpha: 0.75),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(13),
                    topRight: Radius.circular(10),
                    bottomRight: Radius.circular(14),
                    bottomLeft: Radius.circular(10),
                  ),
                  border: Border.all(
                    color: AppColors.leaf.withValues(alpha: 0.10),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: AppType.inter(
                        12,
                        weight: 650,
                        color: AppColors.leafDark,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 14,
                      color: AppColors.leafDark,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
