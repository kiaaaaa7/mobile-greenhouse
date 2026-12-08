
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/sensors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/notice_banner.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models.dart';
import '../../state/greenhouse_state.dart';
import 'widgets/actuator_panel.dart';
import 'widgets/kpi_strip.dart';
import 'widgets/sensor_card.dart';
import 'widgets/weather_widget.dart';

// ============================================================
// DASHBOARD SCREEN
// ============================================================

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.state,
    required this.onOpenSettings,
  });

  final GreenhouseState state;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        if (state.initialLoading && state.latest == null) {
          return const _DashboardSkeleton();
        }

        final latest = state.latest;

        return RefreshIndicator(
          color: AppColors.leaf,
          backgroundColor: AppColors.card,
          onRefresh: () => state.refresh(manual: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
            children: [
              // ------------------------------------------------
              // DASHBOARD HERO
              // ------------------------------------------------

              _DashboardHero(
                isDemo: state.isDemo,
              ),

              const SizedBox(height: 16),

              // ------------------------------------------------
              // DEMO NOTICE
              // ------------------------------------------------

              if (state.isDemo) ...[
                NoticeBanner(
                  title: 'Mode demo aktif',
                  message:
                  'Nilai sensor dan aktuator di layar ini '
                      'merupakan simulasi, bukan pembacaan '
                      'greenhouse yang sebenarnya.',
                  tone: NoticeTone.demo,
                  actionLabel: 'Ubah sumber data',
                  onAction: onOpenSettings,
                ),
                const SizedBox(height: 10),
              ],

              // ------------------------------------------------
              // ERROR NOTICE
              // ------------------------------------------------

              if (state.mqttAlert != null && state.isMqtt) ...[
                NoticeBanner(
                  title: 'Peringatan sistem (MQTT)',
                  message: state.mqttAlert!,
                  tone: NoticeTone.warning,
                ),
                const SizedBox(height: 10),
              ],

              if (state.showErrorBanner) ...[
                NoticeBanner(
                  title: 'Gagal memuat data',
                  message: state.error!,
                  tone: NoticeTone.error,
                  actionLabel: 'Muat ulang',
                  onAction: () => state.refresh(manual: true),
                  onDismiss: state.dismissError,
                ),
                const SizedBox(height: 10),
              ],

              // ------------------------------------------------
              // STALE DATA NOTICE
              // ------------------------------------------------

              if (state.showStaleBanner && state.error == null) ...[
                NoticeBanner(
                  title: 'Data basi',
                  message:
                  'Pembacaan terakhir '
                      '${Fmt.relative(latest?.timestamp)}. '
                      'Periksa node atau koneksi sebelum '
                      'mengambil keputusan.',
                  tone: NoticeTone.warning,
                  onDismiss: state.dismissStaleBanner,
                ),
                const SizedBox(height: 10),
              ],

              // ------------------------------------------------
              // KPI SUMMARY
              // ------------------------------------------------

              if (latest != null) ...[
                KpiStrip(state: state),
                const SizedBox(height: 20),
              ],

              // ------------------------------------------------
              // WEATHER
              // ------------------------------------------------

              WeatherWidget(state: state),

              // ------------------------------------------------
              // EMPTY STATE
              // ------------------------------------------------

              if (latest == null) ...[
                const SizedBox(height: 18),
                AppSurfaceEmpty(
                  hasError: state.error != null,
                  onRetry: () => state.refresh(manual: true),
                ),
              ] else ...[
                // ==============================================
                // SENSOR MONITORING
                // ==============================================

                const SizedBox(height: 27),

                const _SectionAccent(
                  label: 'MONITORING GREENHOUSE',
                ),

                const SizedBox(height: 7),

                SectionHeader(
                  title: 'Ringkasan Kondisi',
                  caption: 'Pantau kondisi greenhouse secara real-time.',
                ),

                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SensorCard(
                        spec: Sensors.temperature,
                        value: latest.temperature,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SensorCard(
                        spec: Sensors.humidity,
                        value: latest.humidity,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SensorCard(
                        spec: Sensors.ph,
                        value: latest.ph,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SensorCard(
                        spec: Sensors.turbidity,
                        value: latest.turbidity,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SensorCard(
                        spec: Sensors.tds,
                        value: latest.tds,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SensorCard(
                        spec: Sensors.waterLevel,
                        value: latest.waterLevel,
                      ),
                    ),
                  ],
                ),

                if (latest.luxMeter != null) ...[
                  const SizedBox(height: 10),
                  SensorWideCard(
                    spec: Sensors.lux,
                    value: latest.luxMeter?.lux,
                  ),
                ],

                // ==============================================
                // LATEST SENSOR DATA
                // ==============================================

                const SizedBox(height: 27),

                const _SectionAccent(
                  label: 'SENSOR RECORDS',
                ),

                const SizedBox(height: 7),

                SectionHeader(
                  title: 'Data sensor terbaru',
                  caption:
                  'Pembacaan terakhir seluruh sensor greenhouse',
                ),

                const SizedBox(height: 14),

                _LatestSensorTable(
                  reading: latest,
                  nodeOnline: state.node?.online,
                ),

                // ==============================================
                // NUTRIENT PUMP MONITORING
                // ==============================================

                const SizedBox(height: 27),

                const _SectionAccent(
                  label: 'NUTRIENT MANAGEMENT',
                ),

                const SizedBox(height: 7),

                SectionHeader(
                  title: 'Monitoring pompa nutrisi',
                  caption: 'Status dan aktivitas pemberian nutrisi',
                ),

                const SizedBox(height: 14),

                _NutrientPumpPanel(
                  isActive: state.actuators.nutrientPump,
                  logs: state.snapshot?.pumpLogs ?? const [],
                  isDemo: state.isDemo,
                ),

                // ==============================================
                // ACTUATOR CONTROL
                // ==============================================

                const SizedBox(height: 27),

                const _SectionAccent(
                  label: 'SYSTEM CONTROL',
                ),

                const SizedBox(height: 7),

                SectionHeader(
                  title: 'Kontrol aktuator',
                  caption: 'Empat perangkat pada greenhouse',
                ),

                const SizedBox(height: 14),

                ActuatorPanel(
                  state: state,
                  demo: state.isDemo,
                ),

                const SizedBox(height: 6),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// DASHBOARD HERO
// ============================================================

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.isDemo,
  });

  final bool isDemo;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  Fmt.longDate(DateTime.now()).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    10.5,
                    weight: 600,
                    color: AppColors.mute,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(
                label: isDemo ? 'Mode Demo' : 'Live',
                tone: isDemo ? ChipTone.demo : ChipTone.success,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_greeting()}, Admin GH',
            style: AppType.hero(
              size: 23,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ringkasan sensor lingkungan, kualitas air nutrisi, dan kontrol aktuator greenhouse.',
            style: AppType.body(
              size: 12.5,
              color: AppColors.mute,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionAccent extends StatelessWidget {
  const _SectionAccent({
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppType.eyebrow(
        size: 10.5,
        color: AppColors.leaf,
      ),
    );
  }
}

// ============================================================
// LATEST SENSOR DATA TABLE
// ============================================================

class _LatestSensorTable extends StatelessWidget {
  const _LatestSensorTable({
    required this.reading,
    required this.nodeOnline,
  });

  final SensorReading reading;
  final bool? nodeOnline;

  @override
  Widget build(BuildContext context) {
    final rows = <_LatestSensorRow>[];

    // Configured DHT22 sensor (DHT_01).
    final dhtIds = DhtSensorIds.all;

    for (final sensorId in dhtIds) {
      final sensor = reading.dhtById(sensorId);

      rows.add(
        _LatestSensorRow(
          sensor: sensorId,
          value: sensor == null
              ? '--'
              : '${sensor.temperature.toStringAsFixed(1)} Â°C / '
              '${sensor.humidity.toStringAsFixed(0)}%',
          status: sensor == null
              ? 'Belum ada data'
              : sensor.online
              ? 'Online'
              : 'Offline',
          statusColor: sensor == null
              ? AppColors.mute
              : sensor.online
              ? AppColors.leafDark
              : AppColors.danger,
          timestamp: sensor?.timestamp,
        ),
      );
    }

    // BH1750 Lux Meter.
    final lux = reading.luxMeter;

    rows.add(
      _LatestSensorRow(
        sensor: 'Lux Meter BH1750',
        value: lux == null ? '--' : '${lux.lux.toStringAsFixed(0)} lux',
        status: lux == null
            ? 'Belum ada data'
            : lux.online
            ? 'Online'
            : 'Offline',
        statusColor: lux == null
            ? AppColors.mute
            : lux.online
            ? AppColors.leafDark
            : AppColors.danger,
        timestamp: lux?.timestamp,
      ),
    );

    // The following values use the selected main node status.
    final nodeStatus = nodeOnline == null
        ? 'Menunggu'
        : nodeOnline!
        ? 'Online'
        : 'Offline';

    final nodeStatusColor = nodeOnline == null
        ? AppColors.mute
        : nodeOnline!
        ? AppColors.leafDark
        : AppColors.danger;

    rows.addAll([
      _LatestSensorRow(
        sensor: 'Suhu utama',
        value: '${reading.temperature.toStringAsFixed(1)} Â°C',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),
      _LatestSensorRow(
        sensor: 'Kelembapan utama',
        value: '${reading.humidity.toStringAsFixed(0)}%',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),
      _LatestSensorRow(
        sensor: 'Sensor pH',
        value: reading.ph.toStringAsFixed(2),
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),
      _LatestSensorRow(
        sensor: 'Sensor TDS',
        value: '${reading.tds.toStringAsFixed(0)} ppm',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),
      _LatestSensorRow(
        sensor: 'Sensor kekeruhan',
        value: '${reading.turbidity.toStringAsFixed(1)} NTU',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),
      _LatestSensorRow(
        sensor: 'Level air',
        value: '${reading.waterLevel.toStringAsFixed(0)}%',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),
    ]);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(23),
          topRight: Radius.circular(17),
          bottomRight: Radius.circular(22),
          bottomLeft: Radius.circular(16),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.leafDark.withValues(alpha: 0.035),
            blurRadius: 13,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(21),
          bottomLeft: Radius.circular(15),
        ),
        child: Column(
          children: [
            // Table introduction.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 12),
              color: AppColors.leafLight.withValues(alpha: 0.34),
              child: Row(
                children: [
                  Icon(
                    Icons.table_chart_outlined,
                    size: 17,
                    color: AppColors.leafDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ringkasan pembacaan sensor',
                      style: AppType.inter(
                        11,
                        weight: 700,
                        color: AppColors.forestDeep,
                      ),
                    ),
                  ),
                  Text(
                    '${rows.length} parameter',
                    style: AppType.inter(
                      9.5,
                      weight: 600,
                      color: AppColors.mute,
                    ),
                  ),
                ],
              ),
            ),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 42,
                dataRowMinHeight: 48,
                dataRowMaxHeight: 58,
                horizontalMargin: 14,
                columnSpacing: 22,
                headingTextStyle: AppType.inter(
                  10,
                  weight: 700,
                  color: AppColors.leafDark,
                ),
                dataTextStyle: AppType.inter(
                  10.5,
                  color: AppColors.ink,
                ),
                dividerThickness: 0.6,
                columns: const [
                  DataColumn(label: Text('Sensor')),
                  DataColumn(label: Text('Pembacaan')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Waktu')),
                ],
                rows: [
                  for (final row in rows)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            row.sensor,
                            style: AppType.inter(
                              10.5,
                              weight: 600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            row.value,
                            style: AppType.inter(
                              10.5,
                              weight: 650,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        DataCell(
                          _SensorTableStatus(
                            label: row.status,
                            color: row.statusColor,
                          ),
                        ),
                        DataCell(
                          Text(
                            row.timestamp == null
                                ? '--'
                                : _formatClock(row.timestamp!),
                            style: AppType.inter(
                              9.5,
                              color: AppColors.mute,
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
    );
  }
}

// ============================================================
// LATEST SENSOR TABLE ROW DATA
// ============================================================

class _LatestSensorRow {
  const _LatestSensorRow({
    required this.sensor,
    required this.value,
    required this.status,
    required this.statusColor,
    required this.timestamp,
  });

  final String sensor;
  final String value;
  final String status;
  final Color statusColor;
  final DateTime? timestamp;
}

// ============================================================
// SENSOR TABLE STATUS
// ============================================================

class _SensorTableStatus extends StatelessWidget {
  const _SensorTableStatus({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppType.inter(
            9.5,
            color: color,
            weight: 650,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// NUTRIENT PUMP MONITORING
// ============================================================

class _NutrientPumpPanel extends StatelessWidget {
  const _NutrientPumpPanel({
    required this.isActive,
    required this.logs,
    required this.isDemo,
  });

  final bool isActive;
  final List<NutrientPumpLog> logs;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final todayLogs = logs.where((log) {
      return log.startedAt.year == now.year &&
          log.startedAt.month == now.month &&
          log.startedAt.day == now.day;
    }).toList()
      ..sort(
            (a, b) => b.startedAt.compareTo(a.startedAt),
      );

    final totalDuration = todayLogs.fold<int>(
      0,
          (total, log) => total + (log.calculatedDurationSeconds ?? 0),
    );

    final recentLogs = todayLogs.take(3).toList();

    final pumpColor = isActive ? AppColors.leaf : AppColors.mute;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(17),
          bottomRight: Radius.circular(22),
          bottomLeft: Radius.circular(16),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.leafDark.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pump status.
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: pumpColor.withValues(alpha: 0.10),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(15),
                    topRight: Radius.circular(11),
                    bottomRight: Radius.circular(16),
                    bottomLeft: Radius.circular(11),
                  ),
                ),
                child: Icon(
                  Icons.water_rounded,
                  color: isActive ? AppColors.leafDark : AppColors.mute,
                  size: 23,
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pompa nutrisi',
                      style: AppType.inter(
                        12,
                        weight: 700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isActive
                          ? 'Pompa sedang menyala'
                          : 'Pompa tidak aktif',
                      style: AppType.inter(
                        10,
                        color: isActive
                            ? AppColors.leafDark
                            : AppColors.mute,
                        weight: 550,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: pumpColor.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: pumpColor.withValues(alpha: 0.12),
                  ),
                ),
                child: Text(
                  isActive ? 'ON' : 'OFF',
                  style: AppType.inter(
                    10,
                    color: isActive ? AppColors.leafDark : AppColors.mute,
                    weight: 700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 19),

          // Daily metrics.
          Row(
            children: [
              Expanded(
                child: _PumpMetric(
                  label: 'Aktivasi hari ini',
                  value: '${todayLogs.length} kali',
                  icon: Icons.repeat_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PumpMetric(
                  label: 'Total durasi',
                  value: _formatDuration(totalDuration),
                  icon: Icons.timer_outlined,
                ),
              ),
            ],
          ),

          const SizedBox(height: 19),

          Container(
            height: 1,
            color: AppColors.line.withValues(alpha: 0.8),
          ),

          const SizedBox(height: 15),

          // History header.
          Row(
            children: [
              Icon(
                Icons.history_rounded,
                color: AppColors.leafDark,
                size: 18,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Aktivitas pompa hari ini',
                  style: AppType.inter(
                    11.5,
                    weight: 700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (isDemo)
                StatusChip(
                  label: 'SIMULASI',
                  tone: ChipTone.demo,
                  dense: true,
                ),
            ],
          ),

          const SizedBox(height: 13),

          if (recentLogs.isEmpty)
            Text(
              'Belum ada catatan aktivitas pompa hari ini.',
              style: AppType.inter(
                11.5,
                color: AppColors.mute,
                height: 1.5,
              ),
            )
          else
            Column(
              children: [
                for (var index = 0; index < recentLogs.length; index++) ...[
                  _PumpLogItem(
                    log: recentLogs[index],
                  ),
                  if (index != recentLogs.length - 1)
                    Divider(
                      color: AppColors.line,
                      height: 20,
                    ),
                ],
              ],
            ),

          if (todayLogs.length > 3) ...[
            const SizedBox(height: 10),
            Text(
              '+${todayLogs.length - 3} aktivitas lainnya',
              style: AppType.inter(
                10.5,
                color: AppColors.leafDark,
                weight: 650,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// PUMP METRIC
// ============================================================

class _PumpMetric extends StatelessWidget {
  const _PumpMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(11),
          bottomRight: Radius.circular(16),
          bottomLeft: Radius.circular(11),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: AppColors.leafDark,
          ),
          const SizedBox(height: 9),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.inter(
              15,
              color: AppColors.ink,
              weight: 700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppType.inter(
              9.5,
              color: AppColors.mute,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PUMP LOG ITEM
// ============================================================

class _PumpLogItem extends StatelessWidget {
  const _PumpLogItem({
    required this.log,
  });

  final NutrientPumpLog log;

  @override
  Widget build(BuildContext context) {
    final modeColor = log.mode == NutrientPumpMode.automatic
        ? AppColors.leafDark
        : AppColors.mute;

    final resultColor = log.succeeded == false
        ? AppColors.danger
        : AppColors.leaf;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: resultColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: resultColor.withValues(alpha: 0.18),
                blurRadius: 5,
                spreadRadius: 1,
              ),
            ],
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatClock(log.startedAt),
                style: AppType.inter(
                  11,
                  color: AppColors.ink,
                  weight: 700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                log.mode.label,
                style: AppType.inter(
                  9.5,
                  color: modeColor,
                ),
              ),
            ],
          ),
        ),

        Text(
          log.calculatedDurationSeconds == null
              ? 'Durasi --'
              : _formatDuration(log.calculatedDurationSeconds!),
          style: AppType.inter(
            10,
            color: AppColors.ink,
            weight: 650,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DATE AND DURATION HELPERS
// ============================================================

String _formatClock(DateTime dateTime) {
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');

  return '$hour:$minute WIB';
}

String _formatDuration(int seconds) {
  final safeSeconds = seconds < 0 ? 0 : seconds;

  final minutes = safeSeconds ~/ 60;
  final remainingSeconds = safeSeconds % 60;

  if (minutes == 0) {
    return '$remainingSeconds detik';
  }

  if (remainingSeconds == 0) {
    return '$minutes menit';
  }

  return '$minutes m $remainingSeconds d';
}

// ============================================================
// EMPTY STATE
// ============================================================

class AppSurfaceEmpty extends StatelessWidget {
  const AppSurfaceEmpty({
    super.key,
    required this.hasError,
    required this.onRetry,
  });

  final bool hasError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(17),
          bottomRight: Radius.circular(22),
          bottomLeft: Radius.circular(16),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.leafDark.withValues(alpha: 0.035),
            blurRadius: 13,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: EmptyState(
        icon: hasError
            ? Icons.cloud_off_outlined
            : Icons.sensors_off_rounded,
        title: hasError
            ? 'Data belum tersedia'
            : 'Menunggu pembacaan',
        message: hasError
            ? 'Periksa sumber data di Pengaturan, lalu muat ulang.'
            : 'Node belum mengirim pembacaan sensor. '
            'Coba muat ulang beberapa saat lagi.',
        actionLabel: 'Muat ulang',
        onAction: onRetry,
      ),
    );
  }
}

// ============================================================
// DASHBOARD SKELETON
// ============================================================

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        // Dashboard hero placeholder.
        Container(
          height: 145,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(27),
              topRight: Radius.circular(19),
              bottomRight: Radius.circular(25),
              bottomLeft: Radius.circular(17),
            ),
            border: Border.all(color: AppColors.line),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(
                width: 110,
                height: 10,
                radius: 5,
              ),
              Spacer(),
              SkeletonBox(
                width: 210,
                height: 25,
                radius: 8,
              ),
              SizedBox(height: 9),
              SkeletonBox(
                width: 135,
                height: 11,
                radius: 5,
              ),
              SizedBox(height: 12),
              SkeletonBox(
                width: 230,
                height: 9,
                radius: 5,
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // KPI placeholder.
        const SkeletonBox(
          width: 90,
          height: 22,
          radius: 8,
        ),

        const SizedBox(height: 14),

        Row(
          children: const [
            Expanded(
              child: SkeletonBox(
                height: 92,
                radius: AppRadius.card,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: SkeletonBox(
                height: 92,
                radius: AppRadius.card,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: const [
            Expanded(
              child: SkeletonBox(
                height: 92,
                radius: AppRadius.card,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: SkeletonBox(
                height: 92,
                radius: AppRadius.card,
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Weather placeholder.
        const SkeletonBox(
          height: 152,
          radius: AppRadius.card,
        ),

        const SizedBox(height: 25),

        // DHT sensor placeholder.
        const Row(
          children: [
            Expanded(child: SensorCardSkeleton()),
            SizedBox(width: 10),
            Expanded(child: SensorCardSkeleton()),
          ],
        ),

        const SizedBox(height: 10),

        const Row(
          children: [
            Expanded(child: SensorCardSkeleton()),
            SizedBox(width: 10),
            Expanded(child: SensorCardSkeleton()),
          ],
        ),

        const SizedBox(height: 24),

        // Monitoring placeholder.
        const SkeletonBox(
          height: 216,
          radius: AppRadius.card,
        ),
      ],
    );
  }
}
