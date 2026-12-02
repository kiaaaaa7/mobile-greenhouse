
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../data/models.dart';

// ============================================================
// EXPORT EXCEPTION
// ============================================================

class ExportException implements Exception {
  const ExportException(this.message);

  final String message;

  @override
  String toString() => message;
}

// ============================================================
// EXPORT RESULT
// ============================================================

class ExportResult {
  const ExportResult({
    required this.fileName,
    required this.path,
  });

  final String fileName;
  final String path;
}

// ============================================================
// STATISTICS EXPORTER
// ============================================================

class StatisticsExporter {
  // Exactly four configured DHT22 sensors.
  static const List<String> _dhtSensorIds = [
    'DHT_01',
    'DHT_02',
    'DHT_03',
    'DHT_04',
  ];

  // ==========================================================
  // EXPORT EXCEL
  // ==========================================================

  Future<ExportResult> export({
    required List<SensorReading> readings,
    required StatsRange range,
    required DataOrigin origin,
    Map<ActuatorId, int>? usage,
    Rect? sharePositionOrigin,
  }) async {
    if (readings.isEmpty) {
      throw const ExportException(
        'Tidak ada data untuk diekspor.',
      );
    }

    try {
      final excel = Excel.createExcel();

      final dataSheet = excel['Data sensor'];
      excel.delete('Sheet1');

      // ------------------------------------------------------
      // SORT READINGS CHRONOLOGICALLY
      // ------------------------------------------------------

      final sortedReadings = [...readings]
        ..sort(
              (a, b) => a.timestamp.compareTo(b.timestamp),
        );

      // ------------------------------------------------------
      // DATA SHEET HEADERS
      // ------------------------------------------------------

      final headers = <String>[
        'Waktu',
        'Suhu utama (°C)',
        'Kelembapan utama (%)',
        'pH',
        'TDS (ppm)',
        'Kekeruhan (NTU)',
        'Level air (%)',
      ];

      // DHT22: temperature, humidity, and status.
      for (final sensorId in _dhtSensorIds) {
        headers.addAll([
          '$sensorId Suhu (°C)',
          '$sensorId Kelembapan (%)',
          '$sensorId Status',
        ]);
      }

      // BH1750.
      headers.addAll([
        'BH1750 Lux (lx)',
        'BH1750 Status',
      ]);

      // Actuators.
      headers.addAll([
        'Kipas',
        'Lampu',
        'Pompa air',
        'Pompa nutrisi',
      ]);

      dataSheet.appendRow([
        for (final header in headers)
          TextCellValue(header),
      ]);

      final timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

      // ------------------------------------------------------
      // DATA SHEET ROWS
      // ------------------------------------------------------

      for (final reading in sortedReadings) {
        final row = <CellValue>[
          TextCellValue(
            timeFormat.format(reading.timestamp),
          ),

          // Main ESP32 readings.
          _numberCell(reading.temperature),
          _numberCell(reading.humidity),
          _numberCell(reading.ph),
          _numberCell(reading.tds),
          _numberCell(reading.turbidity),
          _numberCell(reading.waterLevel),
        ];

        // ----------------------------------------------
        // FOUR DHT22 SENSORS
        // ----------------------------------------------

        for (final sensorId in _dhtSensorIds) {
          final dht = _findDht(
            reading,
            sensorId,
          );

          row.addAll([
            _dhtMeasurement(
              dht,
                  (sensor) => sensor.temperature,
            ),
            _dhtMeasurement(
              dht,
                  (sensor) => sensor.humidity,
            ),
            TextCellValue(_dhtStatus(dht)),
          ]);
        }

        // ----------------------------------------------
        // BH1750 LUX METER
        // ----------------------------------------------

        final lux = reading.luxMeter;

        row.addAll([
          _luxMeasurement(lux),
          TextCellValue(_luxStatus(lux)),
        ]);

        // ----------------------------------------------
        // ACTUATOR STATES
        // ----------------------------------------------

        row.addAll([
          TextCellValue(
            reading.actuators.fan ? 'ON' : 'OFF',
          ),
          TextCellValue(
            reading.actuators.light ? 'ON' : 'OFF',
          ),
          TextCellValue(
            reading.actuators.waterPump ? 'ON' : 'OFF',
          ),
          TextCellValue(
            reading.actuators.nutrientPump ? 'ON' : 'OFF',
          ),
        ]);

        dataSheet.appendRow(row);
      }

      // ------------------------------------------------------
      // DATA SHEET FORMATTING
      // ------------------------------------------------------

      final headerStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.fromHexString('#1F4A37'),
        backgroundColorHex: ExcelColor.fromHexString('#EAF4EE'),
      );

      for (var column = 0; column < headers.length; column++) {
        final cell = dataSheet.cell(
          CellIndex.indexByColumnRow(
            columnIndex: column,
            rowIndex: 0,
          ),
        );

        cell.cellStyle = headerStyle;

        if (column == 0) {
          dataSheet.setColumnWidth(column, 21);
        } else if (column == 6) {
          dataSheet.setColumnWidth(column, 16);
        } else if (column >= 7 && column <= 18) {
          // DHT22 measurement and status columns.
          dataSheet.setColumnWidth(column, 17);
        } else if (column == 20) {
          dataSheet.setColumnWidth(column, 17);
        } else {
          dataSheet.setColumnWidth(column, 15);
        }
      }

      // ======================================================
      // ACTUATOR USAGE SHEET
      // ======================================================

      if (usage != null && usage.isNotEmpty) {
        final usageSheet = excel['Pemakaian aktuator'];

        usageSheet.appendRow([
          TextCellValue('Aktuator'),
          TextCellValue('Durasi aktif (menit)'),
        ]);

        for (final entry in usage.entries) {
          usageSheet.appendRow([
            TextCellValue(entry.key.label),
            DoubleCellValue(entry.value.toDouble()),
          ]);
        }

        final usageHeaderStyle = CellStyle(
          bold: true,
          fontColorHex: ExcelColor.fromHexString('#1F4A37'),
          backgroundColorHex: ExcelColor.fromHexString('#EAF4EE'),
        );

        for (var column = 0; column < 2; column++) {
          usageSheet
              .cell(
            CellIndex.indexByColumnRow(
              columnIndex: column,
              rowIndex: 0,
            ),
          )
              .cellStyle = usageHeaderStyle;
        }

        usageSheet.setColumnWidth(0, 22);
        usageSheet.setColumnWidth(1, 25);
      }

      // ======================================================
      // INFORMATION SHEET
      // ======================================================

      final infoSheet = excel['Info'];

      infoSheet.appendRow([
        TextCellValue('I-WILL Greenhouse'),
      ]);

      infoSheet.appendRow([
        TextCellValue('Sumber data'),
        TextCellValue(
          origin == DataOrigin.demo
              ? 'Data demo (simulasi lokal)'
              : 'REST API',
        ),
      ]);

      infoSheet.appendRow([
        TextCellValue('Rentang'),
        TextCellValue(
          '${range.label} (${range.caption})',
        ),
      ]);

      infoSheet.appendRow([
        TextCellValue('Dibuat'),
        TextCellValue(
          DateFormat('yyyy-MM-dd HH:mm:ss').format(
            DateTime.now(),
          ),
        ),
      ]);

      infoSheet.appendRow([
        TextCellValue('Jumlah pembacaan'),
        DoubleCellValue(
          sortedReadings.length.toDouble(),
        ),
      ]);

      infoSheet.appendRow([
        TextCellValue('Sensor DHT22'),
        TextCellValue('4 sensor: DHT_01 sampai DHT_04'),
      ]);

      infoSheet.appendRow([
        TextCellValue('Sensor cahaya'),
        TextCellValue('1 BH1750 Lux Meter'),
      ]);

      infoSheet.appendRow([
        TextCellValue('Parameter utama'),
        TextCellValue(
          'Suhu, kelembapan, pH, TDS, kekeruhan, dan level air',
        ),
      ]);

      if (origin == DataOrigin.demo) {
        infoSheet.appendRow([
          TextCellValue('Catatan'),
          TextCellValue(
            'Nilai sensor pada berkas ini adalah data demo, '
                'bukan pembacaan greenhouse nyata.',
          ),
        ]);
      }

      infoSheet.setColumnWidth(0, 22);
      infoSheet.setColumnWidth(1, 68);

      excel.setDefaultSheet('Data sensor');

      // ======================================================
      // SAVE EXCEL FILE
      // ======================================================

      final bytes = excel.save();

      if (bytes == null || bytes.isEmpty) {
        throw const ExportException(
          'Berkas Excel gagal dibuat.',
        );
      }

      final directory = await getTemporaryDirectory();

      final fileName =
          'i-will-statistik-${range.name}-${Fmt.fileStamp(DateTime.now())}.xlsx';

      final file = File(
        '${directory.path}${Platform.pathSeparator}$fileName',
      );

      await file.writeAsBytes(
        bytes,
        flush: true,
      );

      // ======================================================
      // SHARE EXCEL FILE
      // ======================================================

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
            ),
          ],
          fileNameOverrides: [fileName],
          subject: 'I-WILL Greenhouse — ${range.label}',
          text: origin == DataOrigin.demo
              ? 'Data demo I-WILL Greenhouse, bukan pembacaan greenhouse nyata.'
              : 'Data I-WILL Greenhouse, ${range.label}.',
          sharePositionOrigin: sharePositionOrigin,
        ),
      );

      return ExportResult(
        fileName: fileName,
        path: file.path,
      );
    } on ExportException {
      rethrow;
    } on MissingPluginException {
      throw const ExportException(
        'Fitur berbagi tidak tersedia di perangkat ini.',
      );
    } catch (_) {
      throw const ExportException(
        'Berkas Excel gagal dibuat atau dibagikan. Coba lagi.',
      );
    }
  }

  // ==========================================================
  // FIND DHT SENSOR BY ID
  // ==========================================================

  DhtSensorReading? _findDht(
      SensorReading reading,
      String sensorId,
      ) {
    for (final sensor in reading.dhtSensors) {
      if (sensor.sensorId == sensorId) {
        return sensor;
      }
    }

    return null;
  }

  // ==========================================================
  // SAFE NUMERIC CELL
  // ==========================================================

  CellValue _numberCell(double value) {
    if (!value.isFinite) {
      return TextCellValue('—');
    }

    return DoubleCellValue(value);
  }

  // ==========================================================
  // DHT22 MEASUREMENT CELL
  // ==========================================================

  CellValue _dhtMeasurement(
      DhtSensorReading? sensor,
      double Function(DhtSensorReading) selectValue,
      ) {
    if (sensor == null) {
      return TextCellValue('—');
    }

    final value = selectValue(sensor);

    return _numberCell(value);
  }

  // ==========================================================
  // DHT22 STATUS
  // ==========================================================

  String _dhtStatus(DhtSensorReading? sensor) {
    if (sensor == null) {
      return 'Tidak tersedia';
    }

    return sensor.online ? 'Online' : 'Offline';
  }

  // ==========================================================
  // BH1750 MEASUREMENT CELL
  // ==========================================================

  CellValue _luxMeasurement(LuxMeterReading? sensor) {
    if (sensor == null) {
      return TextCellValue('—');
    }

    return _numberCell(sensor.lux);
  }

  // ==========================================================
  // BH1750 STATUS
  // ==========================================================

  String _luxStatus(LuxMeterReading? sensor) {
    if (sensor == null) {
      return 'Tidak tersedia';
    }

    return sensor.online ? 'Online' : 'Offline';
  }
}
