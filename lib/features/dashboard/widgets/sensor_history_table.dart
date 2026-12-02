
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/models.dart';

// ============================================================
// SENSOR HISTORY TABLE
// ============================================================

class SensorHistoryTable extends StatelessWidget {
  const SensorHistoryTable({
    super.key,
    required this.reading,
    required this.nodeOnline,
  });

  final SensorReading reading;
  final bool? nodeOnline;

  // ==========================================================
  // BUILD TABLE ROWS
  // ==========================================================

  List<_SensorHistoryRow> _buildRows() {
    final rows = <_SensorHistoryRow>[];

    // --------------------------------------------------------
    // FOUR CONFIGURED DHT22 SENSORS
    // --------------------------------------------------------

    // Exactly four DHT22 sensors are configured.
    // Unknown API IDs are intentionally ignored.
    // Missing readings are never replaced with fake values.

    final dhtIds = DhtSensorIds.all;

    for (final sensorId in dhtIds) {
      DhtSensorReading? sensor;

      // Case-insensitive sensor ID matching.
      for (final item in reading.dhtSensors) {
        if (item.sensorId.trim().toUpperCase() ==
            sensorId.trim().toUpperCase()) {
          sensor = item;
          break;
        }
      }

      if (sensor == null) {
        rows.add(
          _SensorHistoryRow(
            sensor: sensorId,
            value: '--',
            status: 'Belum ada data',
            statusColor: AppColors.mute,
            timestamp: null,
          ),
        );

        continue;
      }

      rows.add(
        _SensorHistoryRow(
          sensor: sensorId,
          value:
          '${sensor.temperature.toStringAsFixed(1)} °C / '
              '${sensor.humidity.toStringAsFixed(0)}%',
          status: sensor.online ? 'Online' : 'Offline',
          statusColor:
          sensor.online ? AppColors.leafDark : AppColors.danger,
          timestamp: sensor.timestamp,
        ),
      );
    }

    // --------------------------------------------------------
    // BH1750 LUX METER
    // --------------------------------------------------------

    final lux = reading.luxMeter;

    rows.add(
      _SensorHistoryRow(
        sensor: lux == null
            ? 'Lux Meter BH1750'
            : 'Lux Meter (${lux.sensorId})',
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

    final String nodeStatus;
    final Color nodeStatusColor;

    if (nodeOnline == null) {
      nodeStatus = 'Menunggu';
      nodeStatusColor = AppColors.mute;
    } else if (nodeOnline!) {
      nodeStatus = 'Online';
      nodeStatusColor = AppColors.leafDark;
    } else {
      nodeStatus = 'Offline';
      nodeStatusColor = AppColors.danger;
    }

    // --------------------------------------------------------
    // MAIN SENSOR READINGS
    // --------------------------------------------------------

    // Main sensor values use the selected ESP node connection.
    // Individual heartbeat information is not available
    // in the current SensorReading model.

    rows.addAll([
      _LatestMainSensorRow(
        sensor: 'Suhu utama',
        value: '${reading.temperature.toStringAsFixed(1)} °C',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ).toHistoryRow(),

      _SensorHistoryRow(
        sensor: 'Kelembapan utama',
        value: '${reading.humidity.toStringAsFixed(0)}%',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),

      _SensorHistoryRow(
        sensor: 'Sensor pH',
        value: reading.ph.toStringAsFixed(2),
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),

      _SensorHistoryRow(
        sensor: 'Sensor TDS',
        value: '${reading.tds.toStringAsFixed(0)} ppm',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),

      _SensorHistoryRow(
        sensor: 'Sensor kekeruhan',
        value: '${reading.turbidity.toStringAsFixed(1)} NTU',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),

      _SensorHistoryRow(
        sensor: 'Level air',
        value: '${reading.waterLevel.toStringAsFixed(0)}%',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),
    ]);

    return rows;
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();

    const outerRadius = BorderRadius.only(
      topLeft: Radius.circular(24),
      topRight: Radius.circular(17),
      bottomRight: Radius.circular(23),
      bottomLeft: Radius.circular(16),
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: outerRadius,
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.78),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.leafDark.withValues(alpha: 0.045),
            blurRadius: 15,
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
        borderRadius: outerRadius,
        child: Stack(
          children: [
            // ------------------------------------------------
            // ORGANIC BACKGROUND DETAIL
            // ------------------------------------------------

            Positioned(
              right: -35,
              top: -45,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: -0.28,
                  child: Container(
                    width: 130,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.leafLight.withValues(
                        alpha: 0.16,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(65),
                        topRight: Radius.circular(30),
                        bottomRight: Radius.circular(68),
                        bottomLeft: Radius.circular(36),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ------------------------------------------------
            // TABLE CONTENT
            // ------------------------------------------------

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --------------------------------------------
                // TABLE HEADER
                // --------------------------------------------

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    15,
                    14,
                    15,
                    13,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.leafLight,
                              AppColors.sage.withValues(alpha: 0.55),
                            ],
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(13),
                            topRight: Radius.circular(9),
                            bottomRight: Radius.circular(14),
                            bottomLeft: Radius.circular(9),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.analytics_outlined,
                          size: 18,
                          color: AppColors.leafDark,
                        ),
                      ),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rekaman sensor',
                              style: AppType.inter(
                                12,
                                weight: 700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Ringkasan pembacaan terbaru',
                              style: AppType.inter(
                                9.5,
                                color: AppColors.mute,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.leafLight.withValues(
                            alpha: 0.68,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppRadius.chip,
                          ),
                          border: Border.all(
                            color: AppColors.leaf.withValues(
                              alpha: 0.10,
                            ),
                          ),
                        ),
                        child: Text(
                          '${rows.length} entri',
                          style: AppType.inter(
                            9.5,
                            weight: 700,
                            color: AppColors.leafDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Header divider.
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 14,
                  ),
                  color: AppColors.line.withValues(alpha: 0.8),
                ),

                // --------------------------------------------
                // DATA TABLE
                // --------------------------------------------

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 43,
                    dataRowMinHeight: 49,
                    dataRowMaxHeight: 59,
                    horizontalMargin: 14,
                    columnSpacing: 22,
                    dividerThickness: 0.6,
                    headingTextStyle: AppType.inter(
                      10,
                      weight: 700,
                      color: AppColors.leafDark,
                    ),
                    dataTextStyle: AppType.inter(
                      10.5,
                      color: AppColors.ink,
                    ),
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
                                style: AppType.inter(
                                  10.5,
                                  weight: 650,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),

                            // Sensor reading.
                            DataCell(
                              Text(
                                row.value,
                                style: AppType.inter(
                                  10.5,
                                  weight: 600,
                                  color: row.value == '--'
                                      ? AppColors.mute
                                      : AppColors.ink,
                                ),
                              ),
                            ),

                            // Connection status.
                            DataCell(
                              _SensorHistoryStatus(
                                label: row.status,
                                color: row.statusColor,
                              ),
                            ),

                            // Reading timestamp.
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

                // --------------------------------------------
                // TABLE FOOTER
                // --------------------------------------------

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    14,
                    10,
                    14,
                    12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.page.withValues(alpha: 0.72),
                    border: Border(
                      top: BorderSide(
                        color: AppColors.line.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.mute,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Status DHT22 dan BH1750 mengikuti data '
                              'sensor. Status parameter utama mengikuti '
                              'koneksi node terpilih.',
                          style: AppType.inter(
                            9.5,
                            color: AppColors.mute,
                            height: 1.45,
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
// SENSOR HISTORY ROW DATA
// ============================================================

class _SensorHistoryRow {
  const _SensorHistoryRow({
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
// MAIN SENSOR ROW HELPER
// ============================================================

class _LatestMainSensorRow {
  const _LatestMainSensorRow({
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

  _SensorHistoryRow toHistoryRow() {
    return _SensorHistoryRow(
      sensor: sensor,
      value: value,
      status: status,
      statusColor: statusColor,
      timestamp: timestamp,
    );
  }
}

// ============================================================
// SENSOR STATUS INDICATOR
// ============================================================

class _SensorHistoryStatus extends StatelessWidget {
  const _SensorHistoryStatus({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(
          color: color.withValues(alpha: 0.10),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppType.inter(
              9,
              weight: 650,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// TIME FORMAT
// ============================================================

String _formatClock(DateTime dateTime) {
  final local = dateTime.toLocal();

  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');

  return '$hour:$minute WIB';
}
