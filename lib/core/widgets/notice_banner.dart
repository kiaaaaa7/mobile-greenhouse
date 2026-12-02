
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

    final showAction = actionLabel != null && onAction != null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(15),
          bottomRight: Radius.circular(19),
          bottomLeft: Radius.circular(13),
        ),
        boxShadow: [
          BoxShadow(
            color: foreground.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(15),
          bottomRight: Radius.circular(19),
          bottomLeft: Radius.circular(13),
        ),
        child: Stack(
          children: [
            // Main gradient surface.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(background, Colors.white, 0.24)!,
                      background,
                    ],
                  ),
                  border: Border.all(
                    color: foreground.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
              ),
            ),

            // Soft decorative organic shapes.
            Positioned(
              top: -35,
              right: 35,
              child: _NoticeDecoration(
                size: 100,
                color: foreground.withValues(alpha: 0.045),
              ),
            ),
            Positioned(
              bottom: -48,
              right: -15,
              child: _NoticeDecoration(
                size: 115,
                color: foreground.withValues(alpha: 0.055),
              ),
            ),

            // Accent strip.
            Positioned(
              left: 0,
              top: 13,
              bottom: 13,
              child: Container(
                width: 3,
                decoration: BoxDecoration(
                  color: foreground.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(13, 13, 8, 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon surface.
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(15),
                        topRight: Radius.circular(11),
                        bottomRight: Radius.circular(15),
                        bottomLeft: Radius.circular(10),
                      ),
                      color: Colors.white.withValues(alpha: 0.65),
                      border: Border.all(
                        color: foreground.withValues(alpha: 0.10),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: foreground.withValues(alpha: 0.07),
                          blurRadius: 9,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 20,
                      color: foreground,
                    ),
                  ),

                  const SizedBox(width: 11),

                  // Content.
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: AppType.inter(
                              13,
                              weight: 700,
                              color: foreground,
                              height: 1.3,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            message,
                            style: AppType.inter(
                              12,
                              color: foreground.withValues(alpha: 0.88),
                              height: 1.5,
                            ),
                          ),

                          if (showAction) ...[
                            const SizedBox(height: 9),

                            PressScale(
                              onTap: onAction!,
                              haptic: false,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                  horizontal: 1,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      actionLabel!,
                                      style: AppType.inter(
                                        12,
                                        weight: 700,
                                        color: foreground,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 15,
                                      color: foreground,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Dismiss button.
                  if (onDismiss != null) ...[
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: IconButton(
                        onPressed: onDismiss,
                        tooltip: 'Tutup peringatan',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        iconSize: 17,
                        style: IconButton.styleFrom(
                          foregroundColor: foreground.withValues(
                            alpha: 0.75,
                          ),
                          backgroundColor: Colors.white.withValues(
                            alpha: 0.35,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        icon: const Icon(
                          Icons.close_rounded,
                        ),
                      ),
                    ),
                  ] else
                    const SizedBox(width: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoticeDecoration extends StatelessWidget {
  const _NoticeDecoration({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: -0.28,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(size * 0.48),
              topRight: Radius.circular(size * 0.25),
              bottomRight: Radius.circular(size * 0.48),
              bottomLeft: Radius.circular(size * 0.25),
            ),
          ),
        ),
      ),
    );
  }
}
