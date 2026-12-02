import 'package:flutter/material.dart';

import '../../../core/format.dart';
import '../../../core/sensors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../core/widgets/status_chip.dart';

class WaterPanel extends StatelessWidget {
  const WaterPanel({super.key, required this.level});

  final double? level;

  void _showTankDetail(BuildContext context, String message) {
    showAppSheet<void>(
      context,
      builder: (_) => _TankDetailSheet(
        level: level,
        critical: WaterLevel.isCritical(level ?? 100),
        message: message,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final critical = level != null && WaterLevel.isCritical(level!);
    final statusChip = level == null
        ? const StatusChip(label: 'Tanpa data', tone: ChipTone.neutral)
        : critical
        ? const StatusChip(label: 'Kritis', tone: ChipTone.danger)
        : const StatusChip(label: 'Cukup', tone: ChipTone.success);

    final message = level == null
        ? 'Belum ada pembacaan level air.'
        : critical
        ? 'Level air di bawah batas kritis. Periksa pompa dan pasokan.'
        : 'Level air cukup untuk sirkulasi nutrisi.';

    return Semantics(
      label: level == null
          ? 'Tangki air tanpa data'
          : 'Tangki air ${Fmt.number(level!, 0)} persen, batas kritis 40 persen',
      child: AppSurface(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AppIconTile(
                  icon: Icons.water_drop_outlined,
                  size: 28,
                  color: AppColors.info,
                  background: AppColors.infoSoft,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Tangki air',
                    style: AppType.inter(14, weight: 650, color: AppColors.ink),
                  ),
                ),
                statusChip,
              ],
            ),
            const SizedBox(height: 13),
            SizedBox(
              height: 146,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Tank(
                    level: level,
                    critical: critical,
                    onTap: () => _showTankDetail(context, message),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              level == null ? '—' : Fmt.number(level!, 0),
                              style: AppType.numeric(
                                35,
                                weight: 580,
                                color: critical
                                    ? AppColors.danger
                                    : AppColors.ink,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '%',
                              style: AppType.inter(
                                14,
                                weight: 550,
                                color: AppColors.mute,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            11.5,
                            color: critical ? AppColors.danger : AppColors.mute,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.warningFill,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Batas kritis 40%',
                              style: AppType.inter(
                                10.5,
                                weight: 550,
                                color: AppColors.mute,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        const Divider(height: 1, color: AppColors.line),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            const Icon(
                              Icons.touch_app_outlined,
                              size: 13,
                              color: AppColors.mute,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                'Ketuk tabung untuk detail level air.',
                                style: AppType.inter(
                                  9.5,
                                  color: AppColors.mute,
                                  height: 1.3,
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
          ],
        ),
      ),
    );
  }
}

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
    final target = ((level ?? 0) / 100).clamp(0.0, 1.0);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 1)
        : const Duration(milliseconds: 320);
    return Semantics(
      button: true,
      label: 'Lihat detail tangki air',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: target),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return CustomPaint(
              size: const Size(64, 146),
              painter: _TankPainter(level: value, critical: critical),
            );
          },
        ),
      ),
    );
  }
}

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
    return AppSheetFrame(
      title: 'Level air',
      subtitle: 'Ambang kritis aplikasi: 40% dari kapasitas tangki.',
      heightFactor: 0.58,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          AppSurface(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      level == null ? '—' : Fmt.number(level!, 0),
                      style: AppType.numeric(
                        46,
                        weight: 600,
                        color: critical ? AppColors.danger : AppColors.ink,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '%',
                      style: AppType.inter(
                        16,
                        weight: 550,
                        color: AppColors.mute,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                StatusChip(
                  label: status,
                  tone: level == null
                      ? ChipTone.neutral
                      : critical
                      ? ChipTone.danger
                      : ChipTone.success,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppType.inter(
                    13,
                    color: AppColors.ink,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Catatan',
            style: AppType.inter(
              11,
              weight: 650,
              color: AppColors.mute,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Nilai ini berasal dari sensor level air pada data demo atau REST API. '
            'Aplikasi tidak mengubah isi tangki; kontrol pompa ada di panel aktuator.',
            style: AppType.inter(12.5, color: AppColors.mute, height: 1.55),
          ),
        ],
      ),
    );
  }
}

class _TankPainter extends CustomPainter {
  const _TankPainter({required this.level, required this.critical});

  final double level;
  final bool critical;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(13),
    );
    final borderColor = critical
        ? AppColors.danger.withValues(alpha: 0.5)
        : AppColors.info.withValues(alpha: 0.38);
    final background = critical ? AppColors.dangerSoft : AppColors.infoSoft;

    canvas.drawRRect(outer, Paint()..color = background);

    final inner = outer.deflate(2.5);
    canvas.save();
    canvas.clipRRect(inner);

    if (level > 0) {
      final fillTop = inner.top + inner.height * (1 - level);
      final fillRect = Rect.fromLTRB(
        inner.left,
        fillTop,
        inner.right,
        inner.bottom,
      );
      final waterColor = critical ? AppColors.danger : AppColors.info;
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          waterColor.withValues(alpha: 0.34),
          waterColor.withValues(alpha: 0.58),
        ],
      ).createShader(fillRect);
      canvas.drawRect(fillRect, Paint()..shader = shader);
      canvas.drawLine(
        Offset(inner.left, fillTop),
        Offset(inner.right, fillTop),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.65)
          ..strokeWidth = 1.4,
      );
    }

    final markerY = inner.top + inner.height * (1 - WaterLevel.critical / 100);
    final markerPaint = Paint()
      ..color = AppColors.warningFill.withValues(alpha: 0.9)
      ..strokeWidth = 1.3;
    for (var x = 3.0; x < size.width - 3; x += 7) {
      canvas.drawLine(
        Offset(x, markerY),
        Offset((x + 3.5).clamp(3, size.width - 3), markerY),
        markerPaint,
      );
    }
    canvas.drawCircle(
      Offset(size.width - 2.5, markerY),
      2.6,
      Paint()..color = AppColors.warningFill,
    );
    canvas.restore();

    canvas.drawRRect(
      outer.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = borderColor,
    );

    final capPaint = Paint()..color = borderColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.22, 0, size.width * 0.56, 3),
        const Radius.circular(2),
      ),
      capPaint,
    );
  }

  @override
  bool shouldRepaint(_TankPainter oldDelegate) {
    return oldDelegate.level != level || oldDelegate.critical != critical;
  }
}
