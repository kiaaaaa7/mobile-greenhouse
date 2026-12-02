
import 'package:flutter/material.dart';

import '../haptics.dart';
import '../motion.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

// ============================================================
// SEGMENT OPTION
// ============================================================

class SegmentOption<T> {
  const SegmentOption(
      this.value,
      this.label, {
        this.icon,
      });

  final T value;
  final String label;
  final IconData? icon;
}

// ============================================================
// GREENTEA SEGMENTED CONTROL
// ============================================================

/// Animated segmented selector with an organic floating plate.
///
/// Existing API is preserved:
/// - options
/// - selected
/// - onChanged
/// - compact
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

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    final selectedIndex = options.indexWhere(
          (option) => option.value == selected,
    );

    final activeIndex = selectedIndex < 0 ? 0 : selectedIndex;

    final duration = AppMotion.duration(
      context,
      AppMotion.quick,
    );

    final height = compact ? 42.0 : 48.0;

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.lineSoft,
          width: 0.9,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A192F23),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth =
              constraints.maxWidth / options.length;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // ------------------------------------------------
              // FLOATING ACTIVE PLATE
              // ------------------------------------------------

              AnimatedPositioned(
                duration: duration,
                curve: AppMotion.easeOut,
                left: segmentWidth * activeIndex,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 1,
                    vertical: 1,
                  ),
                  child: _OrganicActivePlate(
                    compact: compact,
                  ),
                ),
              ),

              // ------------------------------------------------
              // SEGMENT OPTIONS
              // ------------------------------------------------

              Row(
                children: [
                  for (var index = 0;
                  index < options.length;
                  index++)
                    Expanded(
                      child: _SegmentItem<T>(
                        option: options[index],
                        selected: index == activeIndex,
                        compact: compact,
                        duration: duration,
                        onTap: () {
                          if (index == activeIndex) {
                            return;
                          }

                          tapHaptic();

                          onChanged(
                            options[index].value,
                          );
                        },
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

// ============================================================
// ORGANIC ACTIVE PLATE
// ============================================================

class _OrganicActivePlate extends StatelessWidget {
  const _OrganicActivePlate({
    required this.compact,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.sageGradient,

        // Slightly asymmetric corners give the plate
        // a softer organic character.
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(compact ? 17 : 20),
          topRight: Radius.circular(compact ? 13 : 16),
          bottomRight: Radius.circular(compact ? 19 : 22),
          bottomLeft: Radius.circular(compact ? 14 : 17),
        ),

        border: Border.all(
          color: Colors.white.withValues(alpha: 0.86),
          width: 1,
        ),

        boxShadow: const [
          BoxShadow(
            color: Color(0x1C243B2C),
            blurRadius: 8,
            spreadRadius: -2,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x66FFFFFF),
            blurRadius: 2,
            offset: Offset(0, -1),
          ),
        ],
      ),
      child: Stack(
        children: [
          // --------------------------------------------------
          // TOP LIGHT REFLECTION
          // --------------------------------------------------

          Positioned(
            left: 12,
            right: 12,
            top: 3,
            child: Container(
              height: 1.5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),

          // --------------------------------------------------
          // BOTTOM LIME DETAIL
          // --------------------------------------------------

          Positioned(
            bottom: 3,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: compact ? 13 : 17,
                height: 2,
                decoration: BoxDecoration(
                  color: AppColors.lime.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SEGMENT ITEM
// ============================================================

class _SegmentItem<T> extends StatelessWidget {
  const _SegmentItem({
    required this.option,
    required this.selected,
    required this.compact,
    required this.duration,
    required this.onTap,
  });

  final SegmentOption<T> option;
  final bool selected;
  final bool compact;
  final Duration duration;
  final VoidCallback onTap;

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? AppColors.forestDeep
        : AppColors.mute;

    return Semantics(
      selected: selected,
      button: true,
      label: option.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.easeOut,
          alignment: Alignment.center,
          child: AnimatedDefaultTextStyle(
            duration: duration,
            curve: AppMotion.easeOut,
            style: AppType.inter(
              compact ? 11.5 : 12.5,
              weight: selected ? 750 : 550,
              color: foreground,
              letterSpacing: selected ? 0.05 : 0,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 3,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ------------------------------------------
                  // OPTIONAL ICON
                  // ------------------------------------------

                  if (option.icon != null) ...[
                    AnimatedScale(
                      duration: duration,
                      curve: AppMotion.easeOut,
                      scale: selected ? 1.08 : 1.0,
                      child: Icon(
                        option.icon,
                        size: compact ? 14 : 16,
                        color: selected
                            ? AppColors.forest
                            : AppColors.mute,
                      ),
                    ),

                    const SizedBox(width: 5),
                  ],

                  // ------------------------------------------
                  // LABEL
                  // ------------------------------------------

                  Flexible(
                    child: Text(
                      option.label,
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
    );
  }
}
