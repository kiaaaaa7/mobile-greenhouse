import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../data/models.dart';

class ExportException implements Exception {
  const ExportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ExportResult {
  const ExportResult({
    required this.fileName,
    required this.path,
  });

  final String fileName;
  final String path;
}

class StatisticsExporter {
  static const String _dhtSensorId = DhtSensorIds.dht01;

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

      final sortedReadings = [...readings]
        ..sort(
          (a, b) => a.timestamp.compareTo(b.timestamp),
        );

      final headers = <String>[
        'Waktu',
        'Suhu utama (°C)',
        'Kelembapan utama (%)',
        'pH',
        'TDS (ppm)',
        'Kekeruhan (NTU)',
        'Level air (%)',
        '$_dhtSensorId Suhu (°C)',
        '$_dhtSensorId Kelembapan (%)',
        '$_dhtSensorId Status',
        'BH1750 Lux (lx)',
        'BH1750 Status',
        'Kipas',
        'Lampu',
        'Pompa air',
        'Pompa nutrisi',
      ];

      dataSheet.appendRow([
        for (final header in headers) TextCellValue(header),
      ]);

      final timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

      for (final reading in sortedReadings) {
        final dht = _findDht(reading, _dhtSensorId);
        final lux = reading.luxMeter;

        dataSheet.appendRow(<CellValue>[
          TextCellValue(
            timeFormat.format(reading.timestamp),
          ),
          _numberCell(reading.temperature),
          _numberCell(reading.humidity),
          _numberCell(reading.ph),
          _numberCell(reading.tds),
          _numberCell(reading.turbidity),
          _numberCell(reading.waterLevel),
          _dhtMeasurement(
            dht,
            (sensor) => sensor.temperature,
          ),
          _dhtMeasurement(
            dht,
            (sensor) => sensor.humidity,
          ),
          TextCellValue(_dhtStatus(dht)),
          _luxMeasurement(lux),
          TextCellValue(_luxStatus(lux)),
          TextCellValue(reading.actuators.fan ? 'ON' : 'OFF'),
          TextCellValue(reading.actuators.light ? 'ON' : 'OFF'),
          TextCellValue(reading.actuators.waterPump ? 'ON' : 'OFF'),
          TextCellValue(reading.actuators.nutrientPump ? 'ON' : 'OFF'),
        ]);
      }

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
        } else if (column >= 7 && column <= 11) {
          dataSheet.setColumnWidth(column, 17);
        } else {
          dataSheet.setColumnWidth(column, 15);
        }
      }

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

        for (var column = 0; column < 2; column++) {
          usageSheet
              .cell(
                CellIndex.indexByColumnRow(
                  columnIndex: column,
                  rowIndex: 0,
                ),
              )
              .cellStyle = headerStyle;
        }

        usageSheet.setColumnWidth(0, 22);
        usageSheet.setColumnWidth(1, 25);
      }

      final infoSheet = excel['Info'];

      infoSheet.appendRow([
        TextCellValue('GH Monitor'),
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
        TextCellValue('Sensor suhu dan kelembapan'),
        TextCellValue('DHT22 ($_dhtSensorId)'),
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

      infoSheet.setColumnWidth(0, 28);
      infoSheet.setColumnWidth(1, 68);

      excel.setDefaultSheet('Data sensor');

      final bytes = excel.save();

      if (bytes == null || bytes.isEmpty) {
        throw const ExportException(
          'Berkas Excel gagal dibuat.',
        );
      }

      final directory = await getTemporaryDirectory();

      final fileName =
          'gh-monitor-statistik-${range.name}-${Fmt.fileStamp(DateTime.now())}.xlsx';

      final file = File(
        '${directory.path}${Platform.pathSeparator}$fileName',
      );

      await file.writeAsBytes(
        bytes,
        flush: true,
      );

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
          subject: 'GH Monitor: ${range.label}',
          text: origin == DataOrigin.demo
              ? 'Data demo GH Monitor, bukan pembacaan greenhouse nyata.'
              : 'Data GH Monitor, ${range.label}.',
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

  CellValue _numberCell(double value) {
    if (!value.isFinite) {
      return TextCellValue('-');
    }

    return DoubleCellValue(value);
  }

  CellValue _dhtMeasurement(
    DhtSensorReading? sensor,
    double Function(DhtSensorReading) selectValue,
  ) {
    if (sensor == null) {
      return TextCellValue('-');
    }

    return _numberCell(selectValue(sensor));
  }

  String _dhtStatus(DhtSensorReading? sensor) {
    if (sensor == null) {
      return 'Tidak tersedia';
    }

    return sensor.online ? 'Online' : 'Offline';
  }

  CellValue _luxMeasurement(LuxMeterReading? sensor) {
    if (sensor == null) {
      return TextCellValue('-');
    }

    return _numberCell(sensor.lux);
  }

  String _luxStatus(LuxMeterReading? sensor) {
    if (sensor == null) {
      return 'Tidak tersedia';
    }

    return sensor.online ? 'Online' : 'Offline';
  }
}
