import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/format.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../core/widgets/notice_banner.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../data/models.dart';
import '../../../state/greenhouse_state.dart';

/// BMKG weather for Cikutra, Bandung. The card compares outdoor temperature
/// with the greenhouse average so the difference is readable at a glance.
class WeatherWidget extends StatelessWidget {
  const WeatherWidget({super.key, required this.state});

  final GreenhouseState state;

  @override
  Widget build(BuildContext context) {
    final weather = state.weather;
    if (weather == null) {
      if (state.weatherError != null && !state.weatherLoading) {
        return NoticeBanner(
          title: 'Cuaca BMKG tidak tersedia',
          message: state.weatherError!,
          tone: NoticeTone.warning,
          actionLabel: 'Coba lagi',
          onAction: state.refreshWeather,
        );
      }
      return const _WeatherSkeleton();
    }

    final inside = state.averageTemperatureValue;
    final difference = inside == null ? null : weather.temperature - inside;
    final location = weather.location.isEmpty
        ? 'Cikutra, Bandung'
        : weather.location;

    return AppSurface(
      color: Color.alphaBlend(
        AppColors.info.withValues(alpha: 0.035),
        AppColors.card,
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_outlined, size: 15, color: AppColors.info),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Cuaca luar ruangan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    11,
                    weight: 600,
                    color: AppColors.mute,
                    height: 1.2,
                  ),
                ),
              ),
              _LocationChip(label: location),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _WeatherGlyph(weather: weather),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              Fmt.number(weather.temperature, 1),
                              style: AppType.fraunces(
                                32,
                                weight: 560,
                                color: AppColors.ink,
                              ).copyWith(height: 1.05),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '°C',
                              style: AppType.inter(
                                11,
                                weight: 550,
                                color: AppColors.mute,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      weather.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.inter(
                        11.5,
                        weight: 500,
                        color: AppColors.ink,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (difference != null) ...[
                const SizedBox(width: 8),
                _DifferenceBadge(difference: difference),
              ],
            ],
          ),
          const SizedBox(height: 11),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: _WeatherDetail(
                  icon: Icons.water_drop_outlined,
                  label: 'Kelembapan',
                  value: weather.humidity == null
                      ? '—'
                      : '${Fmt.number(weather.humidity!, 0)}%',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _WeatherDetail(
                  icon: Icons.air_rounded,
                  label: 'Angin',
                  value: _windLabel(weather),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            _sourceLabel(weather),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.inter(9.5, color: AppColors.mute, height: 1.25),
          ),
          if (state.weatherError != null) ...[
            const SizedBox(height: 7),
            Row(
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 13,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Gagal memperbarui cuaca BMKG.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.inter(
                      10,
                      color: AppColors.warning,
                      height: 1.2,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: state.refreshWeather,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: AppType.inter(10.5, weight: 650),
                  ),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _windLabel(WeatherData weather) {
    final speed = weather.windSpeed;
    if (speed == null) return '—';
    final direction = weather.windDirection;
    final value = '${Fmt.number(speed, 1)} m/s';
    return direction == null || direction.isEmpty
        ? value
        : '$value · $direction';
  }

  String _sourceLabel(WeatherData weather) {
    final updated = weather.observedAt == null
        ? null
        : 'diperbarui ${Fmt.relative(weather.observedAt)}';
    if (weather.isDemo) {
      return ['Simulasi demo, bukan data BMKG', ?updated].join(' · ');
    }
    return ['Prakiraan BMKG', ?updated].join(' · ');
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 148),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.place_outlined, size: 12, color: AppColors.info),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.inter(
                11.5,
                weight: 600,
                color: AppColors.info,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeatherGlyph extends StatelessWidget {
  const _WeatherGlyph({required this.weather});

  final WeatherData weather;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      _iconFor(weather.description),
      size: 30,
      color: AppColors.info,
    );
    final url = weather.iconUrl;
    return Semantics(
      label: 'Ikon cuaca ${weather.description}',
      child: Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.infoSoft,
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
        child: url == null || url.isEmpty
            ? fallback
            : SvgPicture.network(
                url,
                width: 36,
                height: 36,
                placeholderBuilder: (_) => fallback,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }

  IconData _iconFor(String description) {
    final text = description.toLowerCase();
    if (text.contains('petir') || text.contains('thunder')) {
      return Icons.thunderstorm_rounded;
    }
    if (text.contains('hujan') || text.contains('rain')) {
      return Icons.grain_rounded;
    }
    if (text.contains('kabut') || text.contains('fog')) {
      return Icons.cloud_queue_rounded;
    }
    if (text.contains('cerah berawan') || text.contains('partly')) {
      return Icons.wb_cloudy_rounded;
    }
    if (text.contains('cerah') || text.contains('sun')) {
      return Icons.wb_sunny_rounded;
    }
    if (text.contains('berawan') || text.contains('cloud')) {
      return Icons.cloud_rounded;
    }
    return Icons.wb_cloudy_rounded;
  }
}

class _DifferenceBadge extends StatelessWidget {
  const _DifferenceBadge({required this.difference});

  final double difference;

  @override
  Widget build(BuildContext context) {
    final positive = difference >= 0;
    final color = positive ? AppColors.success : AppColors.danger;
    final background = positive ? AppColors.successSoft : AppColors.dangerSoft;
    final value = '${positive ? '+' : '-'}${Fmt.number(difference.abs(), 1)}°C';
    return Tooltip(
      message: positive
          ? 'Suhu luar lebih hangat dari rata-rata greenhouse'
          : 'Suhu luar lebih dingin dari rata-rata greenhouse',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: AppType.inter(
                12,
                weight: 650,
                color: color,
                height: 1.1,
              ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            Text(
              'vs dalam',
              style: AppType.inter(
                9,
                weight: 500,
                color: color.withValues(alpha: 0.85),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeatherDetail extends StatelessWidget {
  const _WeatherDetail({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.mute),
        const SizedBox(width: 5),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label ',
                  style: AppType.inter(
                    10.5,
                    color: AppColors.mute,
                    height: 1.2,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: AppType.inter(
                    10.5,
                    weight: 600,
                    color: AppColors.ink,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _WeatherSkeleton extends StatelessWidget {
  const _WeatherSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      height: 152,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              SkeletonBox(width: 15, height: 15, radius: 4),
              SizedBox(width: 6),
              SkeletonBox(width: 72, height: 10, radius: 5),
              Spacer(),
              SkeletonBox(width: 86, height: 18, radius: 6),
            ],
          ),
          const Spacer(),
          Row(
            children: const [
              SkeletonBox(width: 52, height: 52, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 76, height: 26, radius: 6),
                    SizedBox(height: 6),
                    SkeletonLine(widthFactor: 0.62, height: 10),
                  ],
                ),
              ),
              SizedBox(width: 10),
              SkeletonBox(width: 54, height: 34, radius: 6),
            ],
          ),
          const Spacer(),
          SkeletonLine(widthFactor: 0.74, height: 10),
        ],
      ),
    );
  }
}
