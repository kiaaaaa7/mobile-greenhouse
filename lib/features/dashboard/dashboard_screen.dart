
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/sensors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/notice_banner.dart';
import '../../core/widgets/page_title.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models.dart';
import '../../state/greenhouse_state.dart';
import 'widgets/actuator_panel.dart';
import 'widgets/kpi_strip.dart';
import 'widgets/sensor_card.dart';
import 'widgets/water_panel.dart';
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
        // ----------------------------------------------------
        // INITIAL LOADING
        // ----------------------------------------------------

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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              // =================================================
              // PAGE HEADER
              // =================================================

              PageTitle(
                eyebrow: 'Dashboard',
                title: 'Ringkasan greenhouse',
                subtitle: Fmt.longDate(DateTime.now()),
                trailing: state.isDemo
                    ? const StatusChip(
                  label: 'Data demo',
                  tone: ChipTone.demo,
                  icon: Icons.science_outlined,
                )
                    : const StatusChip(
                  label: 'REST API',
                  tone: ChipTone.info,
                  icon: Icons.cloud_outlined,
                ),
              ),

              const SizedBox(height: 16),

              // =================================================
              // DEMO NOTICE
              // =================================================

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

              // =================================================
              // ERROR NOTICE
              // =================================================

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

              // =================================================
              // STALE DATA NOTICE
              // =================================================

              if (state.showStaleBanner &&
                  state.error == null) ...[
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

              // =================================================
              // KPI SUMMARY
              // =================================================

              if (latest != null) ...[
                KpiStrip(state: state),
                const SizedBox(height: 14),
              ],

              // =================================================
              // WEATHER
              // =================================================

              WeatherWidget(state: state),

              // =================================================
              // EMPTY STATE
              // =================================================

              if (latest == null) ...[
                const SizedBox(height: 14),
                AppSurfaceEmpty(
                  hasError: state.error != null,
                  onRetry: () => state.refresh(manual: true),
                ),
              ] else ...[
                // =================================================
                // DHT22 SENSOR MONITORING
                // =================================================

                const SizedBox(height: 22),

                SectionHeader(
                  title: 'Monitoring DHT22',
                  caption: 'Suhu dan kelembapan setiap sensor',
                ),

                const SizedBox(height: 12),

                _DhtSensorGrid(
                  readings: latest.dhtSensors,
                ),

                // =================================================
                // LUX METER BH1750
                // =================================================

                const SizedBox(height: 22),

                SectionHeader(
                  title: 'Intensitas cahaya',
                  caption: 'Monitoring Lux Meter BH1750',
                ),

                const SizedBox(height: 12),

                _LuxMeterPanel(
                  reading: latest.luxMeter,
                ),

                // =================================================
                // WATER QUALITY SENSORS
                // =================================================

                const SizedBox(height: 22),

                SectionHeader(
                  title: 'Kualitas air',
                  caption: 'Parameter air nutrisi hidroponik',
                ),

                const SizedBox(height: 12),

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
                        spec: Sensors.tds,
                        value: latest.tds,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                SensorWideCard(
                  spec: Sensors.turbidity,
                  value: latest.turbidity,
                ),

                // =================================================
                // WATER LEVEL
                // =================================================

                const SizedBox(height: 22),

                WaterPanel(
                  level: latest.waterLevel,
                ),

                // =================================================
                // LATEST SENSOR DATA TABLE
                // =================================================

                const SizedBox(height: 22),

                SectionHeader(
                  title: 'Data sensor terbaru',
                  caption:
                  'Pembacaan terakhir seluruh sensor greenhouse',
                ),

                const SizedBox(height: 12),

                _LatestSensorTable(
                  reading: latest,
                  nodeOnline: state.node?.online,
                ),

                // =================================================
                // NUTRIENT PUMP MONITORING
                // =================================================

                const SizedBox(height: 22),

                SectionHeader(
                  title: 'Monitoring pompa nutrisi',
                  caption: 'Status dan riwayat pemberian nutrisi',
                ),

                const SizedBox(height: 12),

                _NutrientPumpPanel(
                  isActive: state.actuators.nutrientPump,
                  logs: state.snapshot?.pumpLogs ?? const [],
                  isDemo: state.isDemo,
                ),

                // =================================================
                // ACTUATOR CONTROL
                // =================================================

                const SizedBox(height: 22),

                SectionHeader(
                  title: 'Kontrol aktuator',
                  caption: 'Empat perangkat pada greenhouse',
                ),

                const SizedBox(height: 12),

                ActuatorPanel(
                  state: state,
                  demo: state.isDemo,
                ),
              ],
            ],
          ),
        );
      },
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

    // --------------------------------------------------------
    // FOUR CONFIGURED DHT22 SENSORS
    // --------------------------------------------------------

    // Only DHT_01 through DHT_04 are displayed.
    // Unknown IDs returned by the API are intentionally ignored.
    // Missing readings are never replaced with fake values.

    final dhtIds = DhtSensorIds.all;

    for (final sensorId in dhtIds) {
      final sensor = reading.dhtById(sensorId);

      rows.add(
        _LatestSensorRow(
          sensor: sensorId,
          value: sensor == null
              ? '--'
              : '${sensor.temperature.toStringAsFixed(1)} °C / '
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

    // --------------------------------------------------------
    // LUX METER
    // --------------------------------------------------------

    final lux = reading.luxMeter;

    rows.add(
      _LatestSensorRow(
        sensor: 'Lux Meter BH1750',
        value: lux == null
            ? '--'
            : '${lux.lux.toStringAsFixed(0)} lux',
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

    // --------------------------------------------------------
    // MAIN NODE STATUS
    // --------------------------------------------------------

    // Main sensor values use the selected node's connection status.
    // They do not represent individual sensor heartbeat information.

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

    // --------------------------------------------------------
    // MAIN SENSOR READINGS
    // --------------------------------------------------------

    rows.addAll([
      _LatestSensorRow(
        sensor: 'Suhu utama',
        value: '${reading.temperature.toStringAsFixed(1)} °C',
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

    // --------------------------------------------------------
    // TABLE CONTAINER
    // --------------------------------------------------------

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.72),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 42,
          dataRowMinHeight: 48,
          dataRowMaxHeight: 58,
          horizontalMargin: 14,
          columnSpacing: 22,
          columns: const [
            DataColumn(
              label: Text('Sensor'),
            ),
            DataColumn(
              label: Text('Pembacaan'),
            ),
            DataColumn(
              label: Text('Status'),
            ),
            DataColumn(
              label: Text('Waktu'),
            ),
          ],
          rows: [
            for (final row in rows)
              DataRow(
                cells: [
                  // Sensor name.
                  DataCell(
                    Text(
                      row.sensor,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // Sensor reading.
                  DataCell(
                    Text(
                      row.value,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  // Sensor or node status.
                  DataCell(
                    _SensorTableStatus(
                      label: row.status,
                      color: row.statusColor,
                    ),
                  ),

                  // Latest reading timestamp.
                  DataCell(
                    Text(
                      row.timestamp == null
                          ? '--'
                          : _formatClock(row.timestamp!),
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(
                        color: AppColors.mute,
                      ),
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
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DHT22 SENSOR GRID
// ============================================================

class _DhtSensorGrid extends StatelessWidget {
  const _DhtSensorGrid({
    required this.readings,
  });

  final List<DhtSensorReading> readings;

  @override
  Widget build(BuildContext context) {
    // Always render exactly the four configured DHT22 sensors.
    // Extra or unknown IDs from API are intentionally ignored.
    // A configured sensor without a reading still gets an empty card.

    final sensorIds = DhtSensorIds.all;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: sensorIds.length,
      gridDelegate:
      const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.30,
      ),
      itemBuilder: (context, index) {
        final sensorId = sensorIds[index];

        final reading = readings.cast<DhtSensorReading?>().firstWhere(
              (item) =>
          item?.sensorId.trim().toUpperCase() ==
              sensorId.trim().toUpperCase(),
          orElse: () => null,
        );

        return _DhtSensorCard(
          sensorId: sensorId,
          reading: reading,
        );
      },
    );
  }
}

// ============================================================
// DHT22 SENSOR CARD
// ============================================================

class _DhtSensorCard extends StatelessWidget {
  const _DhtSensorCard({
    required this.sensorId,
    required this.reading,
  });

  final String sensorId;
  final DhtSensorReading? reading;

  @override
  Widget build(BuildContext context) {
    final available = reading != null;

    final online = reading?.online ?? false;

    final statusColor = !available
        ? AppColors.mute
        : online
        ? AppColors.leaf
        : AppColors.danger;

    final temperature = reading?.temperature;
    final humidity = reading?.humidity;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.72),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --------------------------------------------------
          // SENSOR ID AND CONNECTION STATUS
          // --------------------------------------------------

          Row(
            children: [
              Icon(
                Icons.sensors_rounded,
                size: 17,
                color: AppColors.leafDark,
              ),

              const SizedBox(width: 6),

              Expanded(
                child: Text(
                  sensorId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),

          const Spacer(),

          // --------------------------------------------------
          // TEMPERATURE
          // --------------------------------------------------

          Row(
            children: [
              Icon(
                Icons.thermostat_rounded,
                size: 17,
                color: AppColors.mute,
              ),

              const SizedBox(width: 5),

              Text(
                temperature == null
                    ? '--'
                    : '${temperature.toStringAsFixed(1)} °C',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // --------------------------------------------------
          // HUMIDITY
          // --------------------------------------------------

          Row(
            children: [
              Icon(
                Icons.water_drop_outlined,
                size: 16,
                color: AppColors.mute,
              ),

              const SizedBox(width: 5),

              Text(
                humidity == null
                    ? '--'
                    : '${humidity.toStringAsFixed(0)}%',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const Spacer(),

              Text(
                !available
                    ? 'Belum ada data'
                    : online
                    ? 'Online'
                    : 'Offline',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LUX METER PANEL
// ============================================================

class _LuxMeterPanel extends StatelessWidget {
  const _LuxMeterPanel({
    required this.reading,
  });

  final LuxMeterReading? reading;

  @override
  Widget build(BuildContext context) {
    final available = reading != null;

    final online = reading?.online ?? false;

    final statusColor = !available
        ? AppColors.mute
        : online
        ? AppColors.leaf
        : AppColors.danger;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.72),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --------------------------------------------------
          // LUX HEADER
          // --------------------------------------------------

          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.leaf.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.light_mode_rounded,
                  color: AppColors.leafDark,
                  size: 23,
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lux Meter BH1750',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      reading?.sensorId ?? 'LUX_01',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(
                        color: AppColors.mute,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),

              const SizedBox(width: 6),

              Text(
                !available
                    ? 'Menunggu'
                    : online
                    ? 'Online'
                    : 'Offline',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // --------------------------------------------------
          // LUX READING
          // --------------------------------------------------

          if (reading == null)
            Text(
              'Belum ada pembacaan intensitas cahaya.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                color: AppColors.mute,
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  reading!.lux.toStringAsFixed(0),
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(width: 7),

                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    'lux',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(
                      color: AppColors.mute,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 7),

            Text(
              'Terakhir diperbarui: '
                  '${_formatClock(reading!.timestamp)}',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(
                color: AppColors.mute,
              ),
            ),
          ],
        ],
      ),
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

    // --------------------------------------------------------
    // FILTER TODAY'S PUMP ACTIVITIES
    // --------------------------------------------------------

    final todayLogs = logs.where((log) {
      return log.startedAt.year == now.year &&
          log.startedAt.month == now.month &&
          log.startedAt.day == now.day;
    }).toList()
      ..sort(
            (a, b) => b.startedAt.compareTo(a.startedAt),
      );

    // --------------------------------------------------------
    // TOTAL PUMP DURATION
    // --------------------------------------------------------

    final totalDuration = todayLogs.fold<int>(
      0,
          (total, log) =>
      total + (log.calculatedDurationSeconds ?? 0),
    );

    final recentLogs = todayLogs.take(3).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.72),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --------------------------------------------------
          // PUMP STATUS
          // --------------------------------------------------

          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: (isActive
                      ? AppColors.leaf
                      : AppColors.mute)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.water_rounded,
                  color: isActive
                      ? AppColors.leafDark
                      : AppColors.mute,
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
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      isActive
                          ? 'Pompa sedang menyala'
                          : 'Pompa tidak aktif',
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(
                        color: isActive
                            ? AppColors.leafDark
                            : AppColors.mute,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (isActive
                      ? AppColors.leaf
                      : AppColors.mute)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'ON' : 'OFF',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(
                    color: isActive
                        ? AppColors.leafDark
                        : AppColors.mute,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // --------------------------------------------------
          // DAILY STATISTICS
          // --------------------------------------------------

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

          const SizedBox(height: 18),

          Divider(
            color: AppColors.line,
            height: 1,
          ),

          const SizedBox(height: 14),

          // --------------------------------------------------
          // PUMP HISTORY HEADING
          // --------------------------------------------------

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
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              if (isDemo)
                Text(
                  'SIMULASI',
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(
                    color: AppColors.mute,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // --------------------------------------------------
          // RECENT PUMP ACTIVITIES
          // --------------------------------------------------

          if (recentLogs.isEmpty)
            Text(
              'Belum ada catatan aktivitas pompa hari ini.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                color: AppColors.mute,
              ),
            )
          else
            Column(
              children: [
                for (var index = 0;
                index < recentLogs.length;
                index++) ...[
                  _PumpLogItem(
                    log: recentLogs[index],
                  ),

                  if (index != recentLogs.length - 1)
                    Divider(
                      color: AppColors.line,
                      height: 18,
                    ),
                ],
              ],
            ),

          // --------------------------------------------------
          // REMAINING ACTIVITIES
          // --------------------------------------------------

          if (todayLogs.length > 3) ...[
            const SizedBox(height: 10),

            Text(
              '+${todayLogs.length - 3} aktivitas lainnya',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(
                color: AppColors.leafDark,
                fontWeight: FontWeight.w600,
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
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: AppColors.leafDark,
          ),

          const SizedBox(height: 8),

          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(
              color: AppColors.mute,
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
    final modeColor =
    log.mode == NutrientPumpMode.automatic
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
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatClock(log.startedAt),
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                log.mode.label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(
                  color: modeColor,
                ),
              ),
            ],
          ),
        ),

        Text(
          log.calculatedDurationSeconds == null
              ? 'Durasi --'
              : _formatDuration(
            log.calculatedDurationSeconds!,
          ),
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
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
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.72),
        ),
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
        // ----------------------------------------------------
        // PAGE HEADER
        // ----------------------------------------------------

        PageTitle(
          eyebrow: 'Dashboard',
          title: 'Ringkasan greenhouse',
          subtitle: Fmt.longDate(DateTime.now()),
        ),

        const SizedBox(height: 16),

        // ----------------------------------------------------
        // KPI PLACEHOLDER
        // ----------------------------------------------------

        const SkeletonBox(
          width: 90,
          height: 22,
          radius: 8,
        ),

        const SizedBox(height: 22),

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

        const SizedBox(height: 22),

        // ----------------------------------------------------
        // WEATHER PLACEHOLDER
        // ----------------------------------------------------

        const SkeletonBox(
          height: 152,
          radius: AppRadius.card,
        ),

        const SizedBox(height: 22),

        // ----------------------------------------------------
        // SENSOR PLACEHOLDERS
        // ----------------------------------------------------

        Row(
          children: const [
            Expanded(child: SensorCardSkeleton()),
            SizedBox(width: 10),
            Expanded(child: SensorCardSkeleton()),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: const [
            Expanded(child: SensorCardSkeleton()),
            SizedBox(width: 10),
            Expanded(child: SensorCardSkeleton()),
          ],
        ),

        const SizedBox(height: 22),

        // ----------------------------------------------------
        // MONITORING PLACEHOLDER
        // ----------------------------------------------------

        const SkeletonBox(
          height: 216,
          radius: AppRadius.card,
        ),
      ],
    );
  }
}
