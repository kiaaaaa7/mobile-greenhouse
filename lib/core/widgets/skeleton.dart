
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Static warm-grey placeholders.
///
/// Deliberately uses no shimmer animation to keep loading states
/// calm and lightweight on mid-range devices.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.skeleton,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class SkeletonLine extends StatelessWidget {
  const SkeletonLine({
    super.key,
    this.widthFactor = 1,
    this.height = 11,
  });

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor.clamp(0.0, 1.0),
      child: SkeletonBox(
        height: height,
        radius: 6,
      ),
    );
  }
}

class SensorCardSkeleton extends StatelessWidget {
  const SensorCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    const cardRadius = BorderRadius.only(
      topLeft: Radius.circular(23),
      topRight: Radius.circular(17),
      bottomRight: Radius.circular(22),
      bottomLeft: Radius.circular(16),
    );

    return Container(
      height: 132,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: cardRadius,
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.72),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.leafDark.withValues(alpha: 0.045),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.65),
            blurRadius: 4,
            offset: const Offset(-2, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: cardRadius,
        child: Stack(
          children: [
            // Subtle organic background decoration.
            Positioned(
              top: -34,
              right: -20,
              child: Container(
                width: 105,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.skeleton.withValues(alpha: 0.28),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(48),
                    topRight: Radius.circular(35),
                    bottomRight: Radius.circular(52),
                    bottomLeft: Radius.circular(32),
                  ),
                ),
              ),
            ),

            Positioned(
              bottom: -43,
              left: 36,
              child: Container(
                width: 90,
                height: 75,
                decoration: BoxDecoration(
                  color: AppColors.skeleton.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Loading placeholders.
            const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(
                        width: 28,
                        height: 28,
                        radius: 10,
                      ),
                      SkeletonBox(
                        width: 46,
                        height: 17,
                        radius: 7,
                      ),
                    ],
                  ),

                  Spacer(),

                  SkeletonLine(
                    widthFactor: 0.5,
                    height: 11,
                  ),

                  SizedBox(height: 8),

                  SkeletonBox(
                    width: 88,
                    height: 22,
                    radius: 7,
                  ),

                  SizedBox(height: 12),

                  SkeletonBox(
                    height: 4,
                    radius: 3,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
