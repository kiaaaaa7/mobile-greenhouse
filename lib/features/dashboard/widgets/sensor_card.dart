import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sensors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../core/widgets/status_chip.dart';

class SensorCard extends StatelessWidget {
  const SensorCard({super.key, required this.spec, required this.value});

  final SensorSpec spec;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final status = spec.statusFor(value);
    final accent = _accentFor(status);
    final chip = _chipFor(status);
    final valueText = value == null ? '—' : Fmt.number(value!, spec.decimals);

    return Semantics(
      label: _semanticsLabel(spec, valueText, status),
      child: Tooltip(
        message: '${spec.description}\nAmbang normal ${spec.rangeLabel()}',
        child: AppSurface(
          height: 138,
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIconTile(
                    icon: spec.icon,
                    size: 27,
                    color: accent,
                    background: status == SensorStatus.warning
                        ? AppColors.warningSoft
                        : status == SensorStatus.unknown
                        ? AppColors.skeleton
                        : AppColors.leafLight,
                  ),
                  const Spacer(),
                  chip,
                ],
              ),
              const SizedBox(height: 9),
              Text(
                spec.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  11,
                  weight: 550,
                  color: AppColors.mute,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.numeric(
                        24,
                        color: AppColors.ink,
                      ).copyWith(height: 1.15),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    spec.unit,
                    style: AppType.inter(
                      10.5,
                      weight: 550,
                      color: AppColors.mute,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                spec.rangeLabel(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(9.5, color: AppColors.mute, height: 1.2),
              ),
              const SizedBox(height: 6),
              _ProgressTrack(progress: spec.progressFor(value), color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wide variant for the fifth sensor, so the grid stays readable while all
/// five agronomy parameters keep their own card.
class SensorWideCard extends StatelessWidget {
  const SensorWideCard({super.key, required this.spec, required this.value});

  final SensorSpec spec;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final status = spec.statusFor(value);
    final accent = _accentFor(status);
    final valueText = value == null ? '—' : Fmt.number(value!, spec.decimals);

    return Semantics(
      label: _semanticsLabel(spec, valueText, status),
      child: Tooltip(
        message: '${spec.description}\nAmbang normal ${spec.rangeLabel()}',
        child: AppSurface(
          height: 112,
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIconTile(
                    icon: spec.icon,
                    size: 27,
                    color: accent,
                    background: status == SensorStatus.warning
                        ? AppColors.warningSoft
                        : status == SensorStatus.unknown
                        ? AppColors.skeleton
                        : AppColors.leafLight,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      spec.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.inter(
                        11,
                        weight: 550,
                        color: AppColors.mute,
                        height: 1.2,
                      ),
                    ),
                  ),
                  _chipFor(status),
                ],
              ),
              const Spacer(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    valueText,
                    style: AppType.numeric(
                      26,
                      color: AppColors.ink,
                    ).copyWith(height: 1.1),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    spec.unit,
                    style: AppType.inter(
                      10.5,
                      weight: 550,
                      color: AppColors.mute,
                      height: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    spec.rangeLabel(),
                    style: AppType.inter(
                      9.5,
                      color: AppColors.mute,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              _ProgressTrack(progress: spec.progressFor(value), color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

Color _accentFor(SensorStatus status) => switch (status) {
  SensorStatus.normal => AppColors.leaf,
  SensorStatus.warning => AppColors.warning,
  SensorStatus.unknown => AppColors.mute,
};

Widget _chipFor(SensorStatus status) => switch (status) {
  SensorStatus.normal => const StatusChip(
    label: 'Normal',
    tone: ChipTone.success,
  ),
  SensorStatus.warning => const StatusChip(
    label: 'Waspada',
    tone: ChipTone.warning,
  ),
  SensorStatus.unknown => const StatusChip(
    label: 'Tanpa data',
    tone: ChipTone.neutral,
  ),
};

String _semanticsLabel(SensorSpec spec, String valueText, SensorStatus status) {
  final value = valueText == '—'
      ? 'tanpa data'
      : '$valueText ${spec.unit}';
  final condition = switch (status) {
    SensorStatus.normal => 'normal',
    SensorStatus.warning => 'di luar ambang',
    SensorStatus.unknown => 'tanpa data',
  };
  return '${spec.label}, $value, $condition';
}

class _ProgressTrack extends StatelessWidget {
  const _ProgressTrack({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: SizedBox(
        height: 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.skeleton),
            TweenAnimationBuilder<double>(
              tween: Tween(end: progress.clamp(0.0, 1.0)),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? const Duration(milliseconds: 1)
                  : const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value,
                  child: ColoredBox(color: color),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
