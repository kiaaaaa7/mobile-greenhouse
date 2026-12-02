
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models.dart';
import '../../../state/greenhouse_state.dart';

// ============================================================
// KPI STRIP
// ============================================================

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
        // ----------------------------------------------------
        // ROW 1: CONNECTION AND ACTIVE SENSORS
        // ----------------------------------------------------

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CONNECTION
            Expanded(
              child: _KpiCard(
                label: 'Koneksi',
                value: _connectionValue,
                caption: _connectionCaption,
                icon: Icons.wifi_tethering_rounded,
                accent: _connectionTone,
                tinted: true,
              ),
            ),

            const SizedBox(width: 10),

            // ACTIVE SENSOR COUNT
            Expanded(
              child: _KpiCard(
                label: 'Sensor aktif',
                value:
                '${sensorCounts.active}/${sensorCounts.total}',
                caption: 'Sensor terhubung',
                icon: Icons.sensors_rounded,
                accent: sensorCounts.active == 0
                    ? AppColors.mute
                    : sensorCounts.active == sensorCounts.total
                    ? AppColors.leaf
                    : AppColors.warning,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // ----------------------------------------------------
        // ROW 2: INTERVAL AND TOTAL READINGS
        // ----------------------------------------------------

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // READING INTERVAL
            Expanded(
              child: _KpiCard(
                label: 'Interval',
                value: state.sensorReadingIntervalLabel,
                caption: 'Refresh otomatis aplikasi',
                icon: Icons.timer_outlined,
                accent: AppColors.info,
              ),
            ),

            const SizedBox(width: 10),

            // TOTAL READINGS
            Expanded(
              child: _KpiCard(
                label: 'Total pembacaan',
                value: _formatCount(state.readings.length),
                caption: 'Data riwayat yang dimuat',
                icon: Icons.analytics_outlined,
                accent: AppColors.leaf,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================================
  // CONNECTION STATUS
  // ==========================================================

  String get _connectionValue {
    if (state.node == null) {
      return 'Menunggu';
    }

    return state.nodeOnline ? 'Online' : 'Offline';
  }

  String get _connectionCaption {
    final node = state.node;

    if (node == null) {
      return 'Belum terhubung';
    }

    if (state.error != null) {
      return '${node.id} · Gagal memperbarui';
    }

    if (state.isStale) {
      return '${node.id} · Data basi';
    }

    return node.id;
  }

  Color get _connectionTone {
    if (state.node == null) {
      return AppColors.mute;
    }

    if (state.error != null || state.isStale) {
      return AppColors.warning;
    }

    if (!state.nodeOnline) {
      return AppColors.danger;
    }

    return AppColors.leaf;
  }

  // ==========================================================
  // SENSOR COUNTS
  // ==========================================================

  _SensorCountSummary get _sensorCounts {
    final latest = state.latest;

    // --------------------------------------------------------
    // FOUR CONFIGURED DHT22 SENSORS
    // --------------------------------------------------------

    // Only DHT_01, DHT_02, DHT_03, and DHT_04
    // are included in the sensor count.
    //
    // Additional IDs returned by the API are ignored.

    final configuredDhtIds = DhtSensorIds.all
        .map((id) => id.trim().toUpperCase())
        .toSet();

    final totalDhtCount = configuredDhtIds.length;

    // --------------------------------------------------------
    // MAIN SENSOR COUNT
    // --------------------------------------------------------

    // Four main sensors:
    // pH, TDS, turbidity, and water level.

    const mainSensorCount = 4;

    // --------------------------------------------------------
    // BH1750 LUX METER
    // --------------------------------------------------------

    const luxSensorCount = 1;

    // Total configured sensors:
    // 4 DHT22 + 1 BH1750 + 4 main sensors = 9.

    final totalSensors = totalDhtCount +
        luxSensorCount +
        mainSensorCount;

    // --------------------------------------------------------
    // NO LATEST READING OR NODE OFFLINE
    // --------------------------------------------------------

    if (latest == null || !state.nodeOnline) {
      return _SensorCountSummary(
        active: 0,
        total: totalSensors,
      );
    }

    // --------------------------------------------------------
    // COUNT ONLINE DHT22 SENSORS
    // --------------------------------------------------------

    final activeDhtIds = latest.dhtSensors
        .where((sensor) {
      final normalizedId =
      sensor.sensorId.trim().toUpperCase();

      return configuredDhtIds.contains(normalizedId) &&
          sensor.online;
    })
        .map(
          (sensor) => sensor.sensorId.trim().toUpperCase(),
    )
        .toSet();

    // A duplicated sensor ID is counted only once.
    final activeDhtCount = activeDhtIds.length;

    // --------------------------------------------------------
    // COUNT BH1750
    // --------------------------------------------------------

    final activeLuxCount =
    latest.luxMeter?.online == true ? 1 : 0;

    // --------------------------------------------------------
    // COUNT MAIN SENSORS
    // --------------------------------------------------------

    // Main sensor values belong to the selected ESP node.
    // They are counted when the node is online and
    // a latest reading is available.
    //
    // Individual main-sensor heartbeat is not available
    // in the current SensorReading model.

    const activeMainSensorCount = mainSensorCount;

    // --------------------------------------------------------
    // FINAL SENSOR COUNT
    // --------------------------------------------------------

    final activeSensors = activeDhtCount +
        activeLuxCount +
        activeMainSensorCount;

    return _SensorCountSummary(
      active: activeSensors,
      total: totalSensors,
    );
  }
}

// ============================================================
// SENSOR COUNT SUMMARY
// ============================================================

class _SensorCountSummary {
  const _SensorCountSummary({
    required this.active,
    required this.total,
  });

  final int active;
  final int total;
}

// ============================================================
// NUMBER FORMATTER
// ============================================================

String _formatCount(int value) {
  final safeValue = value < 0 ? 0 : value;
  final text = safeValue.toString();

  return text.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
  );
}

// ============================================================
// KPI CARD
// ============================================================

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accent,
    this.tinted = false,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color accent;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final background = tinted
        ? Color.alphaBlend(
      accent.withValues(alpha: 0.09),
      AppColors.card,
    )
        : AppColors.card;

    return Container(
      height: 92,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: tinted
              ? accent.withValues(alpha: 0.18)
              : AppColors.line.withValues(alpha: 0.72),
        ),
        boxShadow: const [
          AppColors.cardShadow,
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --------------------------------------------------
          // LABEL AND ICON
          // --------------------------------------------------

          Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: accent.withValues(alpha: 0.9),
              ),

              const SizedBox(width: 5),

              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    10.5,
                    weight: 600,
                    color: AppColors.mute,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),

          const Spacer(),

          // --------------------------------------------------
          // KPI VALUE
          // --------------------------------------------------

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.inter(
              18,
              weight: 650,
              color: tinted ? accent : AppColors.ink,
              height: 1.1,
            ).copyWith(
              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
            ),
          ),

          const SizedBox(height: 2),

          // --------------------------------------------------
          // KPI CAPTION
          // --------------------------------------------------

          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.inter(
              10,
              color: AppColors.mute,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
