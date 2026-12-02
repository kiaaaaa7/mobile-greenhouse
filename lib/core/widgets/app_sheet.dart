
import 'package:flutter/material.dart';

import '../motion.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_icon_button.dart';

/// Shared bottom sheet for GREENTEA.
Future<T?> showAppSheet<T>(
    BuildContext context, {
      required WidgetBuilder builder,
    }) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.card,
    barrierColor: const Color(0x52243033),
    elevation: 0,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(30),
        topRight: Radius.circular(22),
      ),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.duration(context, AppMotion.sheet),
      reverseDuration: AppMotion.duration(context, AppMotion.quick),
      curve: AppMotion.sheetCurve,
      reverseCurve: AppMotion.easeOut,
    ),
    builder: builder,
  );
}

class AppSheetFrame extends StatelessWidget {
  const AppSheetFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.heightFactor = 0.9,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final double heightFactor;

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;

    const sheetRadius = BorderRadius.only(
      topLeft: Radius.circular(30),
      topRight: Radius.circular(22),
    );

    return FractionallySizedBox(
      heightFactor: heightFactor,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets),
        child: ClipRRect(
          borderRadius: sheetRadius,
          child: Stack(
            children: [
              // Base surface.
              Positioned.fill(
                child: ColoredBox(
                  color: AppColors.card,
                ),
              ),

              // Organic background decoration.
              Positioned(
                top: -65,
                right: -45,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -0.24,
                    child: Container(
                      width: 190,
                      height: 155,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(90),
                          topRight: Radius.circular(48),
                          bottomRight: Radius.circular(95),
                          bottomLeft: Radius.circular(52),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.leafLight.withValues(alpha: 0.48),
                            AppColors.leafLight.withValues(alpha: 0.20),
                            AppColors.card.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Positioned(
                bottom: -75,
                left: -55,
                child: IgnorePointer(
                  child: Container(
                    width: 165,
                    height: 135,
                    decoration: BoxDecoration(
                      color: AppColors.leafLight.withValues(alpha: 0.16),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(75),
                        topRight: Radius.circular(45),
                        bottomRight: Radius.circular(90),
                        bottomLeft: Radius.circular(55),
                      ),
                    ),
                  ),
                ),
              ),

              // Main sheet content.
              Column(
                children: [
                  const SizedBox(height: 11),

                  // Drag handle.
                  Container(
                    width: 39,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // Header.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      21,
                      17,
                      11,
                      16,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Small botanical detail.
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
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
                                  const SizedBox(width: 7),
                                  Container(
                                    width: 25,
                                    height: 1,
                                    color: AppColors.leaf.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppType.fraunces(
                                  24,
                                  color: AppColors.ink,
                                ).copyWith(
                                  fontWeight: FontWeight.w600,
                                  height: 1.15,
                                  letterSpacing: -0.35,
                                ),
                              ),

                              if (subtitle != null) ...[
                                const SizedBox(height: 5),
                                Text(
                                  subtitle!,
                                  style: AppType.inter(
                                    12.5,
                                    color: AppColors.mute,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(width: 10),

                        const AppCloseButton(),
                      ],
                    ),
                  ),

                  // Header divider.
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    color: AppColors.line.withValues(alpha: 0.8),
                  ),

                  // Main content.
                  Expanded(
                    child: child,
                  ),

                  // Optional footer.
                  if (footer != null) ...[
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      color: AppColors.line.withValues(alpha: 0.8),
                    ),
                    SafeArea(
                      top: false,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          13,
                          20,
                          12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.forestDeep.withValues(
                                alpha: 0.045,
                              ),
                              blurRadius: 14,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: footer!,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
