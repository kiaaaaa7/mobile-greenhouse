import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../data/models.dart';
import '../../../state/greenhouse_state.dart';

class KpiStrip extends StatelessWidget {
  const KpiStrip({
    super.key,
    required this.state,
  });

  final GreenhouseState state;

  @override
  Widget build(BuildContext context) {
    final sensorCounts = _sensorCounts;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                label: 'Koneksi',
                value: _connectionValue,
                caption: _connectionCaption,
                icon: Icons.wifi_tethering_rounded,
                accent: _connectionTone,
                iconBackground: _connectionSoft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiTile(
                label: 'Sensor aktif',
                value: '${sensorCounts.active}/${sensorCounts.total}',
                caption: 'DHT22 1, BH1750, air',
                icon: Icons.sensors_rounded,
                accent: sensorCounts.active == sensorCounts.total
                    ? AppColors.leaf
                    : AppColors.warning,
                iconBackground: sensorCounts.active == sensorCounts.total
                    ? AppColors.leafLight
                    : AppColors.warningSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                label: 'Interval',
                value: state.sensorReadingIntervalLabel,
                caption: 'Pembaruan otomatis',
                icon: Icons.schedule_rounded,
                accent: AppColors.info,
                iconBackground: AppColors.infoSoft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiTile(
                label: 'Total pembacaan',
                value: _formatCount(state.readings.length),
                caption: 'Riwayat termuat',
                icon: Icons.analytics_outlined,
                accent: AppColors.forest,
                iconBackground: AppColors.leafLight,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String get _connectionValue {
    if (state.node == null) return 'Menunggu';
    return state.nodeOnline ? 'Online' : 'Offline';
  }

  String get _connectionCaption {
    final node = state.node;
    if (node == null) return 'Belum terhubung';
    if (state.error != null) return '${node.id} · Gagal muat';
    if (state.isStale) return '${node.id} · Data basi';
    return node.id;
  }

  Color get _connectionTone {
    if (state.node == null) return AppColors.mute;
    if (state.error != null || state.isStale) return AppColors.warning;
    if (!state.nodeOnline) return AppColors.danger;
    return AppColors.leaf;
  }

  Color get _connectionSoft {
    if (state.node == null) return AppColors.paper;
    if (state.error != null || state.isStale) return AppColors.warningSoft;
    if (!state.nodeOnline) return AppColors.dangerSoft;
    return AppColors.leafLight;
  }

  _SensorCountSummary get _sensorCounts {
    final latest = state.latest;
    final configuredDhtIds = DhtSensorIds.all
        .map((id) => id.trim().toUpperCase())
        .toSet();

    // 1 DHT22 + 1 BH1750 + 4 water parameters (pH, TDS, turbidity, level) = 6.
    const mainSensorCount = 4;
    const luxSensorCount = 1;
    final totalSensors =
        configuredDhtIds.length + luxSensorCount + mainSensorCount;

    if (latest == null || !state.nodeOnline) {
      return _SensorCountSummary(active: 0, total: totalSensors);
    }

    final activeDhtIds = latest.dhtSensors
        .where((sensor) {
          final normalizedId = sensor.sensorId.trim().toUpperCase();
          return configuredDhtIds.contains(normalizedId) && sensor.online;
        })
        .map((sensor) => sensor.sensorId.trim().toUpperCase())
        .toSet();

    final activeLuxCount = latest.luxMeter?.online == true ? 1 : 0;
    final activeSensors =
        activeDhtIds.length + activeLuxCount + mainSensorCount;

    return _SensorCountSummary(active: activeSensors, total: totalSensors);
  }
}

class _SensorCountSummary {
  const _SensorCountSummary({
    required this.active,
    required this.total,
  });

  final int active;
  final int total;
}

String _formatCount(int value) {
  final safeValue = value < 0 ? 0 : value;
  return safeValue.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
      );
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accent,
    required this.iconBackground,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color accent;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      radius: AppRadius.inner,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AppIconTile(
                icon: icon,
                size: 28,
                radius: 8,
                color: accent,
                background: iconBackground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    11.5,
                    weight: 600,
                    color: AppColors.mute,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.numeric(
              16.5,
              weight: 700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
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
    );
  }
}
