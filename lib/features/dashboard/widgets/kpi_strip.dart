
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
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

            Expanded(
              child: _KpiCard(
                label: 'Sensor aktif',
                value: '${sensorCounts.active}/${sensorCounts.total}',
                caption: 'DHT22, BH1750 dan node utama',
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

    // Only the four configured DHT22 sensors are included.
    // Additional API IDs are ignored.

    final configuredDhtIds = DhtSensorIds.all
        .map((id) => id.trim().toUpperCase())
        .toSet();

    final totalDhtCount = configuredDhtIds.length;

    // Main sensor parameters:
    // pH, TDS, turbidity, and water level.

    const mainSensorCount = 4;

    // BH1750 Lux Meter.

    const luxSensorCount = 1;

    // Total:
    // 4 DHT22 + 1 BH1750 + 4 main parameters = 9.

    final totalSensors =
        totalDhtCount + luxSensorCount + mainSensorCount;

    // No latest reading or selected node offline.

    if (latest == null || !state.nodeOnline) {
      return _SensorCountSummary(
        active: 0,
        total: totalSensors,
      );
    }

    // Count unique online DHT22 IDs.

    final activeDhtIds = latest.dhtSensors
        .where((sensor) {
      final normalizedId = sensor.sensorId.trim().toUpperCase();

      return configuredDhtIds.contains(normalizedId) &&
          sensor.online;
    })
        .map((sensor) => sensor.sensorId.trim().toUpperCase())
        .toSet();

    final activeDhtCount = activeDhtIds.length;

    // Count BH1750 only when online.

    final activeLuxCount = latest.luxMeter?.online == true ? 1 : 0;

    // Main sensor readings belong to the selected node.
    // The current model does not expose individual sensor heartbeat.
    // They are counted when the node is online and a latest
    // reading is available.

    const activeMainSensorCount = mainSensorCount;

    final activeSensors =
        activeDhtCount + activeLuxCount + activeMainSensorCount;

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
      accent.withValues(alpha: 0.085),
      AppColors.card,
    )
        : AppColors.card;

    const cardRadius = BorderRadius.only(
      topLeft: Radius.circular(22),
      topRight: Radius.circular(15),
      bottomRight: Radius.circular(21),
      bottomLeft: Radius.circular(15),
    );

    return Container(
      height: 103,
      padding: const EdgeInsets.fromLTRB(12, 11, 11, 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: cardRadius,
        border: Border.all(
          color: tinted
              ? accent.withValues(alpha: 0.19)
              : AppColors.line.withValues(alpha: 0.78),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.055),
            blurRadius: 13,
            offset: const Offset(0, 5),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.65),
            blurRadius: 3,
            offset: const Offset(-1, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(21),
          topRight: Radius.circular(14),
          bottomRight: Radius.circular(20),
          bottomLeft: Radius.circular(14),
        ),
        child: Stack(
          children: [
            // Organic background detail.
            Positioned(
              right: -21,
              bottom: -34,
              child: Transform.rotate(
                angle: -0.35,
                child: Container(
                  width: 83,
                  height: 69,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.055),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(42),
                      topRight: Radius.circular(23),
                      bottomRight: Radius.circular(45),
                      bottomLeft: Radius.circular(24),
                    ),
                  ),
                ),
              ),
            ),

            // Small ambient highlight.
            Positioned(
              right: 12,
              top: -18,
              child: Container(
                width: 44,
                height: 35,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.30),
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label and icon.
                Row(
                  children: [
                    Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.11),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(10),
                          topRight: Radius.circular(7),
                          bottomRight: Radius.circular(11),
                          bottomLeft: Radius.circular(7),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        icon,
                        size: 15,
                        color: accent,
                      ),
                    ),

                    const SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.inter(
                          10.5,
                          weight: 650,
                          color: AppColors.mute,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                // Main KPI value.
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    18,
                    weight: 700,
                    color: tinted ? accent : AppColors.ink,
                    height: 1.1,
                  ).copyWith(
                    fontFeatures: const [
                      FontFeature.tabularFigures(),
                    ],
                    letterSpacing: -0.35,
                  ),
                ),

                const SizedBox(height: 3),

                // Supporting information.
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    9.5,
                    color: AppColors.mute,
                    height: 1.2,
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

