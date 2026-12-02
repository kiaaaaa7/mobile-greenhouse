import 'package:flutter/material.dart';

import '../motion.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_icon_button.dart';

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
    return FractionallySizedBox(
      heightFactor: heightFactor,
      child: Padding(
        padding: EdgeInsets.only(bottom: viewInsets),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 10, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppType.fraunces(24, color: AppColors.ink),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            style: AppType.inter(
                              12.5,
                              color: AppColors.mute,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const AppCloseButton(),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.line),
            Expanded(child: child),
            if (footer != null) ...[
              const Divider(height: 1, color: AppColors.line),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: footer,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
