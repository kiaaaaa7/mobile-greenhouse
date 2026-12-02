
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
    // DHT22 SENSOR IDENTIFIERS
    // --------------------------------------------------------

    // Include configured DHT sensors and DHT_05.
    // Additional IDs reported by the API are also included.
    final dhtIds = <String>{
      ...DhtSensorIds.all.map(
            (id) => id.trim().toUpperCase(),
      ),
      'DHT_05',
      ...reading.dhtSensors.map(
            (sensor) => sensor.sensorId.trim().toUpperCase(),
      ),
    }..removeWhere((id) => id.isEmpty);

    final sortedDhtIds = dhtIds.toList()
      ..sort((a, b) => a.compareTo(b));

    // --------------------------------------------------------
    // DHT22 READINGS
    // --------------------------------------------------------

    for (final sensorId in sortedDhtIds) {
      DhtSensorReading? sensor;

      // Case-insensitive sensor ID matching.
      for (final item in reading.dhtSensors) {
        if (item.sensorId.trim().toUpperCase() == sensorId) {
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
          statusColor: sensor.online
              ? AppColors.leafDark
              : AppColors.danger,
          timestamp: sensor.timestamp,
        ),
      );
    }

    // --------------------------------------------------------
    // LUX METER BH1750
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

    rows.addAll([
      _SensorHistoryRow(
        sensor: 'Suhu utama',
        value: '${reading.temperature.toStringAsFixed(1)} °C',
        status: nodeStatus,
        statusColor: nodeStatusColor,
        timestamp: reading.timestamp,
      ),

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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(
          AppRadius.card,
        ),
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
          dividerThickness: 0.6,
          headingTextStyle: AppType.inter(
            10.5,
            weight: 650,
            color: AppColors.mute,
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
                  // ------------------------------------------------
                  // SENSOR NAME
                  // ------------------------------------------------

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

                  // ------------------------------------------------
                  // SENSOR VALUE
                  // ------------------------------------------------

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

                  // ------------------------------------------------
                  // CONNECTION STATUS
                  // ------------------------------------------------

                  DataCell(
                    _SensorHistoryStatus(
                      label: row.status,
                      color: row.statusColor,
                    ),
                  ),

                  // ------------------------------------------------
                  // READING TIMESTAMP
                  // ------------------------------------------------

                  DataCell(
                    Text(
                      row.timestamp == null
                          ? '--'
                          : _formatClock(row.timestamp!),
                      style: AppType.inter(
                        10,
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
            weight: 600,
            color: color,
          ),
        ),
      ],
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
