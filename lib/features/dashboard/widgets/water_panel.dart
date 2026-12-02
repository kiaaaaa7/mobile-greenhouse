
import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sensors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../core/widgets/status_chip.dart';

// ============================================================
// WATER PANEL
// ============================================================

class WaterPanel extends StatelessWidget {
  const WaterPanel({
    super.key,
    required this.level,
  });

  final double? level;

  // ==========================================================
  // SHOW TANK DETAIL
  // ==========================================================

  void _showTankDetail(
      BuildContext context,
      double? validLevel,
      String message,
      ) {
    final critical = validLevel != null &&
        WaterLevel.isCritical(validLevel);

    showAppSheet<void>(
      context,
      builder: (_) => _TankDetailSheet(
        level: validLevel,
        critical: critical,
        message: message,
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final validLevel = level != null && level!.isFinite
        ? level!
        : null;

    final critical = validLevel != null &&
        WaterLevel.isCritical(validLevel);

    final statusChip = validLevel == null
        ? const StatusChip(
      label: 'Tanpa data',
      tone: ChipTone.neutral,
    )
        : critical
        ? const StatusChip(
      label: 'Kritis',
      tone: ChipTone.danger,
      icon: Icons.warning_amber_rounded,
    )
        : const StatusChip(
      label: 'Cukup',
      tone: ChipTone.success,
      icon: Icons.check_circle_outline_rounded,
    );

    final message = validLevel == null
        ? 'Belum ada pembacaan level air.'
        : critical
        ? 'Level air di bawah batas kritis. Periksa pompa dan pasokan.'
        : 'Level air cukup berdasarkan ambang kritis aplikasi.';

    final accent = validLevel == null
        ? AppColors.mute
        : critical
        ? AppColors.danger
        : AppColors.info;

    return Semantics(
      label: validLevel == null
          ? 'Tangki air tanpa data'
          : 'Tangki air ${Fmt.number(validLevel, 0)} persen, '
          'batas kritis 40 persen',
      child: AppSurface(
        padding: const EdgeInsets.fromLTRB(15, 15, 15, 15),
        clip: true,
        child: Stack(
          children: [
            // ----------------------------------------------
            // ABSTRACT BACKGROUND DETAIL
            // ----------------------------------------------

            Positioned(
              top: -48,
              right: -35,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: -0.3,
                  child: Container(
                    width: 145,
                    height: 115,
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.045),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(70),
                        topRight: Radius.circular(35),
                        bottomRight: Radius.circular(75),
                        bottomLeft: Radius.circular(40),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ----------------------------------------------
            // MAIN CONTENT
            // ----------------------------------------------

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tank heading.
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.infoSoft,
                            AppColors.infoSoft.withValues(alpha: 0.55),
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(14),
                          topRight: Radius.circular(10),
                          bottomRight: Radius.circular(15),
                          bottomLeft: Radius.circular(10),
                        ),
                        border: Border.all(
                          color: AppColors.info.withValues(alpha: 0.10),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.water_drop_outlined,
                        size: 20,
                        color: AppColors.info,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tangki air',
                            style: AppType.inter(
                              13,
                              weight: 700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Water level monitoring',
                            style: AppType.inter(
                              9.5,
                              color: AppColors.mute,
                            ),
                          ),
                        ],
                      ),
                    ),

                    statusChip,
                  ],
                ),

                const SizedBox(height: 16),

                // Tank visualization and reading.
                SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Tank(
                        level: validLevel,
                        critical: critical,
                        onTap: () => _showTankDetail(
                          context,
                          validLevel,
                          message,
                        ),
                      ),

                      const SizedBox(width: 16),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Percentage reading.
                            Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Flexible(
                                  child: Text(
                                    validLevel == null
                                        ? '—'
                                        : Fmt.number(validLevel, 0),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.numeric(
                                      35,
                                      weight: 650,
                                      color: critical
                                          ? AppColors.danger
                                          : AppColors.ink,
                                      height: 1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '%',
                                  style: AppType.inter(
                                    14,
                                    weight: 600,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 7),

                            // Tank condition.
                            Text(
                              message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.inter(
                                11,
                                color: critical
                                    ? AppColors.danger
                                    : AppColors.mute,
                                height: 1.45,
                              ),
                            ),

                            const SizedBox(height: 11),

                            // Critical threshold.
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: AppColors.warningFill,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.warningFill
                                            .withValues(alpha: 0.2),
                                        blurRadius: 5,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'Batas kritis 40%',
                                  style: AppType.inter(
                                    10,
                                    weight: 650,
                                    color: AppColors.mute,
                                  ),
                                ),
                              ],
                            ),

                            const Spacer(),

                            // Detail hint.
                            Container(
                              width: double.infinity,
                              height: 1,
                              color: AppColors.line.withValues(
                                alpha: 0.8,
                              ),
                            ),

                            const SizedBox(height: 9),

                            Row(
                              children: [
                                Icon(
                                  Icons.touch_app_outlined,
                                  size: 14,
                                  color: accent,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Ketuk tangki untuk melihat detail.',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.inter(
                                      9.5,
                                      color: AppColors.mute,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // Bottom supporting note.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.infoSoft.withValues(alpha: 0.45),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(13),
                      topRight: Radius.circular(9),
                      bottomRight: Radius.circular(13),
                      bottomLeft: Radius.circular(9),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.info,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Visualisasi mengikuti nilai sensor level air.',
                          style: AppType.inter(
                            9.5,
                            color: AppColors.mute,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// TANK VISUALIZATION
// ============================================================

class _Tank extends StatelessWidget {
  const _Tank({
    required this.level,
    required this.critical,
    required this.onTap,
  });

  final double? level;
  final bool critical;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rawLevel = level ?? 0;

    final target = rawLevel.isFinite
        ? (rawLevel / 100).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 1)
        : const Duration(milliseconds: 420);

    return Semantics(
      button: true,
      label: 'Lihat detail tangki air',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: target),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return CustomPaint(
              size: const Size(70, 150),
              painter: _TankPainter(
                level: value,
                critical: critical,
              ),
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// TANK DETAIL SHEET
// ============================================================

class _TankDetailSheet extends StatelessWidget {
  const _TankDetailSheet({
    required this.level,
    required this.critical,
    required this.message,
  });

  final double? level;
  final bool critical;
  final String message;

  @override
  Widget build(BuildContext context) {
    final status = level == null
        ? 'Tanpa data'
        : critical
        ? 'Di bawah batas kritis'
        : 'Di atas batas kritis';

    final statusTone = level == null
        ? ChipTone.neutral
        : critical
        ? ChipTone.danger
        : ChipTone.success;

    return AppSheetFrame(
      title: 'Level air',
      subtitle: 'Ambang kritis aplikasi: 40% dari kapasitas tangki.',
      heightFactor: 0.62,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          // Main reading card.
          AppSurface(
            padding: const EdgeInsets.all(18),
            clip: true,
            child: Stack(
              children: [
                Positioned(
                  top: -45,
                  right: -35,
                  child: Container(
                    width: 115,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.06),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(55),
                        topRight: Radius.circular(30),
                        bottomRight: Radius.circular(60),
                        bottomLeft: Radius.circular(30),
                      ),
                    ),
                  ),
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            'Pembacaan saat ini',
                            style: AppType.inter(
                              11,
                              color: AppColors.mute,
                              weight: 600,
                            ),
                          ),
                        ),
                        StatusChip(
                          label: status,
                          tone: statusTone,
                          dense: true,
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          level == null
                              ? '—'
                              : Fmt.number(level!, 0),
                          style: AppType.numeric(
                            46,
                            weight: 650,
                            color: critical
                                ? AppColors.danger
                                : AppColors.ink,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '%',
                          style: AppType.inter(
                            16,
                            weight: 600,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 13),

                    // Threshold scale.
                    _TankThresholdScale(
                      level: level,
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Ambang kritis: 40%',
                      style: AppType.inter(
                        10,
                        color: AppColors.mute,
                        weight: 600,
                      ),
                    ),

                    const SizedBox(height: 13),

                    Container(
                      height: 1,
                      color: AppColors.line,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      message,
                      style: AppType.inter(
                        12.5,
                        color: AppColors.ink,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Explanation.
          Text(
            'CATATAN MONITORING',
            style: AppType.inter(
              9.5,
              weight: 700,
              color: AppColors.leaf,
              letterSpacing: 1.2,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Nilai ini berasal dari sensor level air pada data demo '
                'atau REST API. Ambang 40% digunakan aplikasi untuk '
                'menandai kondisi kritis. Aplikasi tidak mengubah isi '
                'tangki secara otomatis melalui visualisasi ini; '
                'kontrol pompa tersedia pada panel aktuator.',
            style: AppType.inter(
              11.5,
              color: AppColors.mute,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TANK THRESHOLD SCALE
// ============================================================

class _TankThresholdScale extends StatelessWidget {
  const _TankThresholdScale({
    required this.level,
  });

  final double? level;

  @override
  Widget build(BuildContext context) {
    final progress = level == null
        ? 0.0
        : (level!.clamp(0.0, 100.0) / 100).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(
                  color: AppColors.skeleton,
                ),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: level != null &&
                            WaterLevel.isCritical(level!)
                            ? [
                          AppColors.danger,
                          AppColors.danger.withValues(alpha: 0.65),
                        ]
                            : [
                          AppColors.info,
                          AppColors.leaf,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '0%',
              style: AppType.inter(
                9,
                color: AppColors.mute,
              ),
            ),
            Text(
              '40% Kritis',
              style: AppType.inter(
                9,
                color: AppColors.warning,
                weight: 700,
              ),
            ),
            Text(
              '100%',
              style: AppType.inter(
                9,
                color: AppColors.mute,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// TANK CUSTOM PAINTER
// ============================================================

class _TankPainter extends CustomPainter {
  const _TankPainter({
    required this.level,
    required this.critical,
  });

  final double level;
  final bool critical;

  @override
  void paint(Canvas canvas, Size size) {
    final safeLevel = level.isFinite
        ? level.clamp(0.0, 1.0).toDouble()
        : 0.0;

    final bodyRect = Rect.fromLTWH(
      5,
      10,
      size.width - 10,
      size.height - 17,
    );

    final outer = RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(16),
    );

    final borderColor = critical
        ? AppColors.danger.withValues(alpha: 0.55)
        : AppColors.info.withValues(alpha: 0.45);

    final tankBackground = critical
        ? AppColors.dangerSoft
        : AppColors.infoSoft;

    // --------------------------------------------------------
    // SOFT TANK SHADOW
    // --------------------------------------------------------

    canvas.drawRRect(
      outer.shift(const Offset(0, 3)),
      Paint()
        ..color = AppColors.forestDeep.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          5,
        ),
    );

    // --------------------------------------------------------
    // OUTER GLASS BODY
    // --------------------------------------------------------

    canvas.drawRRect(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            tankBackground,
            Colors.white.withValues(alpha: 0.75),
          ],
        ).createShader(bodyRect),
    );

    // --------------------------------------------------------
    // INNER BODY AND WATER
    // --------------------------------------------------------

    final inner = outer.deflate(3);

    canvas.save();
    canvas.clipRRect(inner);

    final waterColor = critical
        ? AppColors.danger
        : AppColors.info;

    if (safeLevel > 0) {
      final fillTop = inner.bottom - inner.height * safeLevel;

      // Gentle wave surface.
      final wavePath = Path()
        ..moveTo(inner.left, inner.bottom)
        ..lineTo(inner.left, fillTop + 2)
        ..quadraticBezierTo(
          inner.center.dx * 0.62 + inner.left * 0.38,
          fillTop - 4,
          inner.center.dx,
          fillTop,
        )
        ..quadraticBezierTo(
          inner.center.dx + inner.width * 0.25,
          fillTop + 5,
          inner.right,
          fillTop - 1,
        )
        ..lineTo(inner.right, inner.bottom)
        ..close();

      final waterPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            waterColor.withValues(alpha: 0.42),
            waterColor.withValues(alpha: 0.61),
            waterColor.withValues(alpha: 0.76),
          ],
        ).createShader(
          Rect.fromLTRB(
            inner.left,
            fillTop,
            inner.right,
            inner.bottom,
          ),
        );

      canvas.drawPath(wavePath, waterPaint);

      // Water surface highlight.
      final surfacePath = Path()
        ..moveTo(inner.left + 2, fillTop + 2)
        ..quadraticBezierTo(
          inner.center.dx,
          fillTop - 3,
          inner.right - 2,
          fillTop - 1,
        );

      canvas.drawPath(
        surfacePath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );

      // Small water bubbles.
      final bubblePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.48);

      if (safeLevel > 0.22) {
        canvas.drawCircle(
          Offset(inner.left + 12, inner.bottom - inner.height * 0.24),
          2,
          bubblePaint,
        );
      }

      if (safeLevel > 0.48) {
        canvas.drawCircle(
          Offset(inner.right - 13, inner.bottom - inner.height * 0.55),
          1.7,
          bubblePaint,
        );
      }
    }

    // --------------------------------------------------------
    // CRITICAL THRESHOLD MARKER
    // --------------------------------------------------------

    final markerY = inner.bottom -
        inner.height * (WaterLevel.critical / 100);

    final markerPaint = Paint()
      ..color = AppColors.warningFill.withValues(alpha: 0.95)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    for (var x = inner.left + 3; x < inner.right - 3; x += 8) {
      canvas.drawLine(
        Offset(x, markerY),
        Offset(
          (x + 3.5).clamp(inner.left, inner.right),
          markerY,
        ),
        markerPaint,
      );
    }

    canvas.restore();

    // --------------------------------------------------------
    // GLASS HIGHLIGHT
    // --------------------------------------------------------

    final highlightPath = Path()
      ..moveTo(bodyRect.left + 7, bodyRect.top + 15)
      ..lineTo(bodyRect.left + 7, bodyRect.bottom - 14);

    canvas.drawPath(
      highlightPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // --------------------------------------------------------
    // BODY OUTLINE
    // --------------------------------------------------------

    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = borderColor,
    );

    // --------------------------------------------------------
    // TANK NECK
    // --------------------------------------------------------

    final neckRect = Rect.fromLTWH(
      size.width * 0.28,
      3,
      size.width * 0.44,
      9,
    );

    final neck = RRect.fromRectAndRadius(
      neckRect,
      const Radius.circular(4),
    );

    canvas.drawRRect(
      neck,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            tankBackground,
          ],
        ).createShader(neckRect),
    );

    canvas.drawRRect(
      neck,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = borderColor,
    );

    // Tank top rim.
    canvas.drawLine(
      Offset(size.width * 0.24, 3),
      Offset(size.width * 0.76, 3),
      Paint()
        ..color = borderColor
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    // --------------------------------------------------------
    // CRITICAL MARKER OUTSIDE THE TANK
    // --------------------------------------------------------

    canvas.drawCircle(
      Offset(size.width - 4, markerY),
      3,
      Paint()..color = AppColors.warningFill,
    );

    canvas.drawCircle(
      Offset(size.width - 4, markerY),
      1.2,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _TankPainter oldDelegate) {
    return oldDelegate.level != level ||
        oldDelegate.critical != critical;
  }
}
