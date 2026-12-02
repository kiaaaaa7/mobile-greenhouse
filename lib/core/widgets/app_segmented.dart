import 'package:flutter/material.dart';

import '../haptics.dart';
import '../motion.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

class SegmentOption<T> {
  const SegmentOption(this.value, this.label, {this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Segmented control with a sliding plate. The plate moves; the labels only
/// settle between two colours, so the motion stays calm.
class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final index = options.indexWhere((option) => option.value == selected);
    final active = index < 0 ? 0 : index;
    final duration = AppMotion.duration(context, AppMotion.quick);

    return Container(
      height: compact ? 40 : 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.skeleton.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.8)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: AppMotion.easeOut,
                left: width * active,
                top: 0,
                bottom: 0,
                width: width,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14243033),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < options.length; i++)
                    Expanded(
                      child: Semantics(
                        selected: i == active,
                        button: true,
                        label: options[i].label,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (i == active) return;
                            tapHaptic();
                            onChanged(options[i].value);
                          },
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: duration,
                              curve: AppMotion.easeOut,
                              style: AppType.inter(
                                compact ? 12.5 : 13,
                                weight: 600,
                                color: i == active
                                    ? AppColors.leafDark
                                    : AppColors.mute,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (options[i].icon != null) ...[
                                    Icon(
                                      options[i].icon,
                                      size: 15,
                                      color: i == active
                                          ? AppColors.leaf
                                          : AppColors.mute,
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Flexible(
                                    child: Text(
                                      options[i].label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
