
import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sensors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../core/widgets/status_chip.dart';

// ============================================================
// SENSOR CARD
// ============================================================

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
    final accent = _accentFor(status);
    final chip = _chipFor(status);

    final valueText = value == null
        ? '—'
        : Fmt.number(value!, spec.decimals);

    final iconBackground = _iconBackground(status);

    return Semantics(
      label: _semanticsLabel(spec, valueText, status),
      child: Tooltip(
        message: '${spec.description}\nAmbang normal ${spec.rangeLabel()}',
        child: AppSurface(
          height: 142,
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
          clip: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Organic decorative artwork.
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _SensorDecorationPainter(
                      accent: accent,
                    ),
                  ),
                ),
              ),

              // Main content.
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --------------------------------------------
                  // SENSOR ICON AND STATUS
                  // --------------------------------------------

                  Row(
                    children: [
                      AppIconTile(
                        icon: spec.icon,
                        size: 29,
                        color: accent,
                        background: iconBackground,
                      ),

                      const Spacer(),

                      chip,
                    ],
                  ),

                  const SizedBox(height: 9),

                  // --------------------------------------------
                  // SENSOR NAME
                  // --------------------------------------------

                  Text(
                    spec.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.inter(
                      10.5,
                      weight: 600,
                      color: AppColors.mute,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 2),

                  // --------------------------------------------
                  // SENSOR READING
                  // --------------------------------------------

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
                          ).copyWith(
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),

                      const SizedBox(width: 4),

                      Text(
                        spec.unit,
                        style: AppType.inter(
                          10,
                          weight: 600,
                          color: AppColors.mute,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // --------------------------------------------
                  // NORMAL RANGE
                  // --------------------------------------------

                  Text(
                    'Ambang ${spec.rangeLabel()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.inter(
                      9,
                      color: AppColors.mute,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // --------------------------------------------
                  // PROGRESS TRACK
                  // --------------------------------------------

                  _ProgressTrack(
                    progress: spec.progressFor(value),
                    color: accent,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// WIDE SENSOR CARD
// ============================================================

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
    final accent = _accentFor(status);
    final valueText = value == null
        ? '—'
        : Fmt.number(value!, spec.decimals);

    return Semantics(
      label: _semanticsLabel(spec, valueText, status),
      child: Tooltip(
        message: '${spec.description}\nAmbang normal ${spec.rangeLabel()}',
        child: AppSurface(
          height: 116,
          padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
          clip: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _SensorDecorationPainter(
                      accent: accent,
                    ),
                  ),
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --------------------------------------------
                  // SENSOR IDENTITY AND STATUS
                  // --------------------------------------------

                  Row(
                    children: [
                      AppIconTile(
                        icon: spec.icon,
                        size: 29,
                        color: accent,
                        background: _iconBackground(status),
                      ),

                      const SizedBox(width: 9),

                      Expanded(
                        child: Text(
                          spec.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            11,
                            weight: 650,
                            color: AppColors.ink,
                          ),
                        ),
                      ),

                      _chipFor(status),
                    ],
                  ),

                  const Spacer(),

                  // --------------------------------------------
                  // VALUE AND NORMAL RANGE
                  // --------------------------------------------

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
                            25,
                            color: AppColors.ink,
                          ).copyWith(
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),

                      const SizedBox(width: 4),

                      Text(
                        spec.unit,
                        style: AppType.inter(
                          10,
                          weight: 600,
                          color: AppColors.mute,
                        ),
                      ),

                      const Spacer(),

                      Flexible(
                        child: Text(
                          'Ambang ${spec.rangeLabel()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AppType.inter(
                            9,
                            color: AppColors.mute,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 7),

                  // --------------------------------------------
                  // PROGRESS TRACK
                  // --------------------------------------------

                  _ProgressTrack(
                    progress: spec.progressFor(value),
                    color: accent,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SENSOR STATUS COLOR
// ============================================================

Color _accentFor(SensorStatus status) {
  return switch (status) {
    SensorStatus.normal => AppColors.leaf,
    SensorStatus.warning => AppColors.warning,
    SensorStatus.unknown => AppColors.mute,
  };
}

// ============================================================
// SENSOR ICON BACKGROUND
// ============================================================

Color _iconBackground(SensorStatus status) {
  return switch (status) {
    SensorStatus.normal => AppColors.leafLight,
    SensorStatus.warning => AppColors.warningSoft,
    SensorStatus.unknown => AppColors.skeleton,
  };
}

// ============================================================
// SENSOR STATUS CHIP
// ============================================================

Widget _chipFor(SensorStatus status) {
  return switch (status) {
    SensorStatus.normal => const StatusChip(
      label: 'Normal',
      tone: ChipTone.success,
      dense: true,
    ),
    SensorStatus.warning => const StatusChip(
      label: 'Waspada',
      tone: ChipTone.warning,
      dense: true,
    ),
    SensorStatus.unknown => const StatusChip(
      label: 'Tanpa data',
      tone: ChipTone.neutral,
      dense: true,
    ),
  };
}

// ============================================================
// ACCESSIBILITY LABEL
// ============================================================

String _semanticsLabel(
    SensorSpec spec,
    String valueText,
    SensorStatus status,
    ) {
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

// ============================================================
// SENSOR DECORATION PAINTER
// ============================================================

class _SensorDecorationPainter extends CustomPainter {
  const _SensorDecorationPainter({
    required this.accent,
  });

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // Soft abstract shape in the upper-right corner.
    final shape = Path()
      ..moveTo(width * 0.76, -height * 0.12)
      ..cubicTo(
        width * 0.92,
        -height * 0.16,
        width * 1.08,
        height * 0.04,
        width * 1.04,
        height * 0.25,
      )
      ..cubicTo(
        width * 1.02,
        height * 0.45,
        width * 0.88,
        height * 0.52,
        width * 0.73,
        height * 0.41,
      )
      ..cubicTo(
        width * 0.62,
        height * 0.28,
        width * 0.65,
        height * 0.01,
        width * 0.76,
        -height * 0.12,
      )
      ..close();

    final shapePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withValues(alpha: 0.10),
          accent.withValues(alpha: 0.025),
        ],
      ).createShader(
        Rect.fromLTWH(
          width * 0.62,
          0,
          width * 0.42,
          height * 0.55,
        ),
      );

    canvas.drawPath(shape, shapePaint);

    // Fine organic leaf line.
    final leafLine = Path()
      ..moveTo(width * 0.82, height * 0.04)
      ..cubicTo(
        width * 0.83,
        height * 0.16,
        width * 0.89,
        height * 0.25,
        width * 0.97,
        height * 0.31,
      );

    final linePaint = Paint()
      ..color = accent.withValues(alpha: 0.17)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(leafLine, linePaint);

    // Small ambient highlight.
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.60);

    canvas.drawCircle(
      Offset(width * 0.91, height * 0.13),
      2,
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SensorDecorationPainter oldDelegate) {
    return oldDelegate.accent != accent;
  }
}

// ============================================================
// SENSOR PROGRESS TRACK
// ============================================================

class _ProgressTrack extends StatelessWidget {
  const _ProgressTrack({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: SizedBox(
        height: 5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(
              color: AppColors.skeleton,
            ),

            TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: safeProgress,
              ),
              duration: disableAnimations
                  ? const Duration(milliseconds: 1)
                  : const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: animatedValue,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          color.withValues(alpha: 0.72),
                          color,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
