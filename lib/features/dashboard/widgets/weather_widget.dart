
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

// ============================================================
// WEATHER WIDGET
// ============================================================

/// BMKG weather for Cikutra, Bandung.
///
/// Compares outdoor temperature with the greenhouse average
/// when an average greenhouse temperature is available.
class WeatherWidget extends StatelessWidget {
  const WeatherWidget({
    super.key,
    required this.state,
  });

  final GreenhouseState state;

  @override
  Widget build(BuildContext context) {
    final weather = state.weather;

    // --------------------------------------------------------
    // WEATHER LOADING OR ERROR
    // --------------------------------------------------------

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

    // --------------------------------------------------------
    // WEATHER COMPARISON
    // --------------------------------------------------------

    final inside = state.averageTemperatureValue;

    final difference = inside == null
        ? null
        : weather.temperature - inside;

    final location = weather.location.isEmpty
        ? 'Cikutra, Bandung'
        : weather.location;

    return AppSurface(
      color: Color.alphaBlend(
        AppColors.info.withValues(alpha: 0.035),
        AppColors.card,
      ),
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 13),
      clip: true,
      child: Stack(
        children: [
          // --------------------------------------------------
          // BOTANICAL WEATHER BACKGROUND
          // --------------------------------------------------

          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _WeatherDecorationPainter(),
              ),
            ),
          ),

          // --------------------------------------------------
          // MAIN CONTENT
          // --------------------------------------------------

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ----------------------------------------------
              // WEATHER HEADER
              // ----------------------------------------------

              Row(
                children: [
                  Container(
                    width: 29,
                    height: 29,
                    decoration: BoxDecoration(
                      color: AppColors.infoSoft.withValues(
                        alpha: 0.85,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(11),
                        topRight: Radius.circular(8),
                        bottomRight: Radius.circular(12),
                        bottomLeft: Radius.circular(8),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.cloud_outlined,
                      size: 17,
                      color: AppColors.info,
                    ),
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CUACA LUAR RUANGAN',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            9.5,
                            weight: 700,
                            color: AppColors.leafDark,
                            letterSpacing: 1.05,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          weather.isDemo
                              ? 'Simulasi cuaca'
                              : 'Informasi cuaca BMKG',
                          style: AppType.inter(
                            9,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 7),

                  _LocationChip(
                    label: location,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ----------------------------------------------
              // MAIN WEATHER INFORMATION
              // ----------------------------------------------

              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _WeatherGlyph(
                    weather: weather,
                  ),

                  const SizedBox(width: 13),

                  // Temperature and description.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment:
                          CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  Fmt.number(
                                    weather.temperature,
                                    1,
                                  ),
                                  style: AppType.fraunces(
                                    34,
                                    weight: 600,
                                    color: AppColors.forestDeep,
                                  ).copyWith(
                                    height: 1.05,
                                    letterSpacing: -0.65,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 3),

                            Text(
                              '°C',
                              style: AppType.inter(
                                12,
                                weight: 600,
                                color: AppColors.mute,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 3),

                        Text(
                          weather.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            11.5,
                            weight: 600,
                            color: AppColors.ink,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Temperature difference.
                  if (difference != null) ...[
                    const SizedBox(width: 7),
                    _DifferenceBadge(
                      difference: difference,
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 17),

              // ----------------------------------------------
              // WEATHER DETAILS
              // ----------------------------------------------

              Row(
                children: [
                  Expanded(
                    child: _WeatherDetail(
                      icon: Icons.water_drop_outlined,
                      label: 'Kelembapan',
                      value: weather.humidity == null
                          ? '—'
                          : '${Fmt.number(weather.humidity!, 0)}%',
                      accent: AppColors.info,
                    ),
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: _WeatherDetail(
                      icon: Icons.air_rounded,
                      label: 'Angin',
                      value: _windLabel(weather),
                      accent: AppColors.leaf,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 13),

              // ----------------------------------------------
              // WEATHER SOURCE
              // ----------------------------------------------

              Container(
                height: 1,
                color: AppColors.line.withValues(alpha: 0.75),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Icon(
                    weather.isDemo
                        ? Icons.science_outlined
                        : Icons.cloud_done_outlined,
                    size: 13,
                    color: AppColors.mute,
                  ),

                  const SizedBox(width: 6),

                  Expanded(
                    child: Text(
                      _sourceLabel(weather),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.inter(
                        9.5,
                        color: AppColors.mute,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),

              // ----------------------------------------------
              // WEATHER UPDATE ERROR
              // ----------------------------------------------

              if (state.weatherError != null) ...[
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.fromLTRB(
                    10,
                    7,
                    5,
                    7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft.withValues(
                      alpha: 0.65,
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 14,
                        color: AppColors.warning,
                      ),

                      const SizedBox(width: 6),

                      Expanded(
                        child: Text(
                          'Gagal memperbarui cuaca BMKG.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            10,
                            color: AppColors.warning,
                            height: 1.3,
                          ),
                        ),
                      ),

                      TextButton(
                        onPressed: state.refreshWeather,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          tapTargetSize:
                          MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: AppColors.warning,
                          textStyle: AppType.inter(
                            10,
                            weight: 700,
                          ),
                        ),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // WIND LABEL
  // ==========================================================

  String _windLabel(WeatherData weather) {
    final speed = weather.windSpeed;

    if (speed == null) {
      return '—';
    }

    final direction = weather.windDirection;
    final value = '${Fmt.number(speed, 1)} m/s';

    if (direction == null || direction.isEmpty) {
      return value;
    }

    return '$value · $direction';
  }

  // ==========================================================
  // WEATHER SOURCE LABEL
  // ==========================================================

  String _sourceLabel(WeatherData weather) {
    final observedAt = weather.observedAt;

    final updated = observedAt == null
        ? null
        : 'diperbarui ${Fmt.relative(observedAt)}';

    final source = weather.isDemo
        ? 'Simulasi demo, bukan data BMKG'
        : 'Prakiraan BMKG';

    // Avoid inserting null elements into the displayed text.
    if (updated == null) {
      return source;
    }

    return '$source · $updated';
  }
}

// ============================================================
// WEATHER LOCATION CHIP
// ============================================================

class _LocationChip extends StatelessWidget {
  const _LocationChip({
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        maxWidth: 148,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.infoSoft.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(
          color: AppColors.info.withValues(alpha: 0.10),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.place_outlined,
            size: 12,
            color: AppColors.info,
          ),

          const SizedBox(width: 4),

          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.inter(
                10,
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

// ============================================================
// WEATHER GLYPH
// ============================================================

class _WeatherGlyph extends StatelessWidget {
  const _WeatherGlyph({
    required this.weather,
  });

  final WeatherData weather;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      _iconFor(weather.description),
      size: 32,
      color: AppColors.info,
    );

    final url = weather.iconUrl;

    return Semantics(
      label: 'Ikon cuaca ${weather.description}',
      child: Container(
        width: 65,
        height: 65,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.95),
              AppColors.infoSoft,
              AppColors.leafLight.withValues(alpha: 0.68),
            ],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(17),
            bottomRight: Radius.circular(25),
            bottomLeft: Radius.circular(17),
          ),
          border: Border.all(
            color: AppColors.info.withValues(alpha: 0.12),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.info.withValues(alpha: 0.09),
              blurRadius: 13,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: url == null || url.isEmpty
            ? fallback
            : SvgPicture.network(
          url,
          width: 42,
          height: 42,
          placeholderBuilder: (_) => fallback,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // FALLBACK WEATHER ICON
  // ----------------------------------------------------------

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

// ============================================================
// TEMPERATURE DIFFERENCE BADGE
// ============================================================

class _DifferenceBadge extends StatelessWidget {
  const _DifferenceBadge({
    required this.difference,
  });

  final double difference;

  @override
  Widget build(BuildContext context) {
    final positive = difference >= 0;

    final color = positive
        ? AppColors.success
        : AppColors.danger;

    final background = positive
        ? AppColors.successSoft
        : AppColors.dangerSoft;

    final value =
        '${positive ? '+' : '-'}${Fmt.number(difference.abs(), 1)}°C';

    return Tooltip(
      message: positive
          ? 'Suhu luar lebih hangat dari rata-rata greenhouse'
          : 'Suhu luar lebih dingin dari rata-rata greenhouse',
      child: Container(
        constraints: const BoxConstraints(
          minWidth: 65,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 9,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: background.withValues(alpha: 0.88),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(14),
            topRight: Radius.circular(10),
            bottomRight: Radius.circular(14),
            bottomLeft: Radius.circular(10),
          ),
          border: Border.all(
            color: color.withValues(alpha: 0.12),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: AppType.inter(
                11.5,
                weight: 700,
                color: color,
                height: 1.2,
              ),
            ),

            const SizedBox(height: 3),

            Text(
              'vs dalam',
              style: AppType.inter(
                8.5,
                weight: 550,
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

// ============================================================
// WEATHER DETAIL
// ============================================================

class _WeatherDetail extends StatelessWidget {
  const _WeatherDetail({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.page.withValues(alpha: 0.72),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(10),
          bottomRight: Radius.circular(15),
          bottomLeft: Radius.circular(10),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 15,
              color: accent,
            ),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    9,
                    color: AppColors.mute,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    10.5,
                    weight: 700,
                    color: AppColors.ink,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// WEATHER DECORATION PAINTER
// ============================================================

class _WeatherDecorationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // Organic upper-right background shape.
    final organicShape = Path()
      ..moveTo(width * 0.73, -height * 0.12)
      ..cubicTo(
        width * 0.90,
        -height * 0.18,
        width * 1.05,
        height * 0.04,
        width * 1.03,
        height * 0.29,
      )
      ..cubicTo(
        width * 1.02,
        height * 0.46,
        width * 0.88,
        height * 0.53,
        width * 0.72,
        height * 0.40,
      )
      ..cubicTo(
        width * 0.61,
        height * 0.26,
        width * 0.61,
        height * 0.02,
        width * 0.73,
        -height * 0.12,
      )
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.info.withValues(alpha: 0.08),
          AppColors.leafLight.withValues(alpha: 0.04),
        ],
      ).createShader(
        Rect.fromLTWH(
          width * 0.60,
          0,
          width * 0.45,
          height * 0.55,
        ),
      );

    canvas.drawPath(organicShape, fillPaint);

    // Fine botanical curve.
    final curve = Path()
      ..moveTo(width * 0.79, height * 0.06)
      ..cubicTo(
        width * 0.84,
        height * 0.17,
        width * 0.91,
        height * 0.25,
        width * 0.99,
        height * 0.31,
      );

    canvas.drawPath(
      curve,
      Paint()
        ..color = AppColors.leaf.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round,
    );

    // Tiny highlights.
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.70);

    canvas.drawCircle(
      Offset(width * 0.91, height * 0.13),
      2.5,
      highlightPaint,
    );

    canvas.drawCircle(
      Offset(width * 0.95, height * 0.18),
      1.3,
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(
      covariant _WeatherDecorationPainter oldDelegate,
      ) {
    return false;
  }
}

// ============================================================
// WEATHER SKELETON
// ============================================================

class _WeatherSkeleton extends StatelessWidget {
  const _WeatherSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      height: 164,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      clip: true,
      child: Stack(
        children: [
          // Organic decorative background.
          Positioned(
            right: -25,
            top: -35,
            child: Container(
              width: 100,
              height: 85,
              decoration: BoxDecoration(
                color: AppColors.infoSoft.withValues(alpha: 0.30),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(50),
                  topRight: Radius.circular(25),
                  bottomRight: Radius.circular(52),
                  bottomLeft: Radius.circular(27),
                ),
              ),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  SkeletonBox(
                    width: 29,
                    height: 29,
                    radius: 9,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: SkeletonBox(
                      width: 115,
                      height: 10,
                      radius: 5,
                    ),
                  ),
                  SkeletonBox(
                    width: 86,
                    height: 20,
                    radius: 7,
                  ),
                ],
              ),

              const Spacer(),

              const Row(
                children: [
                  SkeletonBox(
                    width: 65,
                    height: 65,
                    radius: 18,
                  ),
                  SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(
                          width: 85,
                          height: 30,
                          radius: 7,
                        ),
                        SizedBox(height: 7),
                        SkeletonLine(
                          widthFactor: 0.65,
                          height: 10,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8),
                  SkeletonBox(
                    width: 65,
                    height: 39,
                    radius: 10,
                  ),
                ],
              ),

              const Spacer(),

              const Row(
                children: [
                  Expanded(
                    child: SkeletonBox(
                      height: 43,
                      radius: 10,
                    ),
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: SkeletonBox(
                      height: 43,
                      radius: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
