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
  const SensorCard({
    super.key,
    required this.spec,
    required this.value,
  });

  final SensorSpec spec;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final status = spec.statusFor(value);
    final accent = _accentFor(status, spec.kind);
    final iconBackground = _iconBackground(status, spec.kind);
    final valueText = value == null ? '--' : Fmt.number(value!, spec.decimals);

    return Semantics(
      label: _semanticsLabel(spec, valueText, status),
      child: Tooltip(
        message: '${spec.description}\nAmbang normal ${spec.rangeLabel()}',
        child: AppSurface(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconTile(
                    icon: spec.icon,
                    size: 34,
                    radius: AppRadius.control,
                    color: accent,
                    background: iconBackground,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          spec.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            12.5,
                            weight: 650,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          spec.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            10.5,
                            weight: 500,
                            color: AppColors.mute,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            valueText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.numeric(
                              spec.kind == SensorKind.tds ? 22 : 23,
                              weight: 700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          spec.unit,
                          style: AppType.inter(
                            11.5,
                            weight: 500,
                            color: AppColors.mute,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _chipFor(status),
                ],
              ),
              const SizedBox(height: 12),
              _ProgressTrack(
                progress: spec.progressFor(value),
                color: accent,
              ),
              const SizedBox(height: 6),
              const _ScaleLabels(),
            ],
          ),
        ),
      ),
    );
  }
}

class SensorWideCard extends StatelessWidget {
  const SensorWideCard({
    super.key,
    required this.spec,
    required this.value,
  });

  final SensorSpec spec;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final status = spec.statusFor(value);
    final accent = _accentFor(status, spec.kind);
    final iconBackground = _iconBackground(status, spec.kind);
    final valueText = value == null ? '--' : Fmt.number(value!, spec.decimals);

    return Semantics(
      label: _semanticsLabel(spec, valueText, status),
      child: Tooltip(
        message: '${spec.description}\nAmbang normal ${spec.rangeLabel()}',
        child: AppSurface(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  AppIconTile(
                    icon: spec.icon,
                    size: 34,
                    radius: AppRadius.control,
                    color: accent,
                    background: iconBackground,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          spec.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            13,
                            weight: 650,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          spec.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            11,
                            weight: 500,
                            color: AppColors.mute,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _chipFor(status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    valueText,
                    style: AppType.numeric(
                      23,
                      weight: 700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    spec.unit,
                    style: AppType.inter(
                      12,
                      weight: 500,
                      color: AppColors.mute,
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      spec.rangeLabel(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: AppType.inter(
                        11,
                        weight: 500,
                        color: AppColors.mute,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _ProgressTrack(
                progress: spec.progressFor(value),
                color: accent,
              ),
              const SizedBox(height: 6),
              const _ScaleLabels(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScaleLabels extends StatelessWidget {
  const _ScaleLabels();

  @override
  Widget build(BuildContext context) {
    final style = AppType.inter(
      8.5,
      weight: 600,
      color: AppColors.subtle,
      letterSpacing: 0.4,
      height: 1.1,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('RENDAH', style: style),
        Text('OPTIMAL', style: style),
        Text('TINGGI', style: style),
      ],
    );
  }
}

Color _accentFor(SensorStatus status, SensorKind kind) {
  if (status == SensorStatus.unknown) return AppColors.mute;

  return switch (kind) {
    SensorKind.temperature => AppColors.temperature,
    SensorKind.humidity => AppColors.humidity,
    SensorKind.ph => AppColors.ph,
    SensorKind.tds => AppColors.tds,
    SensorKind.turbidity => AppColors.turbidity,
    SensorKind.lux => AppColors.lux,
    SensorKind.waterLevel => AppColors.water,
  };
}

Color _iconBackground(SensorStatus status, SensorKind kind) {
  if (status == SensorStatus.unknown) return AppColors.skeleton;

  return switch (kind) {
    SensorKind.temperature => AppColors.temperatureSoft,
    SensorKind.humidity => AppColors.humiditySoft,
    SensorKind.ph => AppColors.phSoft,
    SensorKind.tds => AppColors.tdsSoft,
    SensorKind.turbidity => AppColors.turbiditySoft,
    SensorKind.lux => AppColors.luxSoft,
    SensorKind.waterLevel => AppColors.waterSoft,
  };
}

Widget _chipFor(SensorStatus status) {
  return switch (status) {
    SensorStatus.normal => const StatusChip(
        label: 'Optimal',
        tone: ChipTone.success,
        dense: true,
      ),
    SensorStatus.warning => const StatusChip(
        label: 'Waspada',
        tone: ChipTone.warning,
        dense: true,
      ),
    SensorStatus.unknown => const StatusChip(
        label: 'Aktif',
        tone: ChipTone.neutral,
        dense: true,
      ),
  };
}

String _semanticsLabel(
  SensorSpec spec,
  String valueText,
  SensorStatus status,
) {
  final value = valueText == '--' ? 'tanpa data' : '$valueText ${spec.unit}';
  final condition = switch (status) {
    SensorStatus.normal => 'optimal',
    SensorStatus.warning => 'di luar ambang',
    SensorStatus.unknown => 'tanpa ambang',
  };

  return '${spec.label}, $value, $condition';
}

class _ProgressTrack extends StatelessWidget {
  const _ProgressTrack({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final safeProgress =
        progress.isFinite ? progress.clamp(0.0, 1.0).toDouble() : 0.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.paper),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: safeProgress),
              duration: disableAnimations
                  ? const Duration(milliseconds: 1)
                  : const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: animatedValue,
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
