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
  const ExportResult({required this.fileName, required this.path});

  final String fileName;
  final String path;
}

class StatisticsExporter {
  Future<ExportResult> export({
    required List<SensorReading> readings,
    required StatsRange range,
    required DataOrigin origin,
    Map<ActuatorId, int>? usage,
    Rect? sharePositionOrigin,
  }) async {
    if (readings.isEmpty) {
      throw const ExportException('Tidak ada data untuk diekspor.');
    }

    try {
      final excel = Excel.createExcel();
      final dataSheet = excel['Data sensor'];
      excel.delete('Sheet1');

      dataSheet.appendRow([
        TextCellValue('Waktu'),
        TextCellValue('Suhu (°C)'),
        TextCellValue('Kelembapan (%)'),
        TextCellValue('pH'),
        TextCellValue('TDS (ppm)'),
        TextCellValue('Kekeruhan (NTU)'),
        TextCellValue('Level air (%)'),
        TextCellValue('Kipas'),
        TextCellValue('Lampu'),
        TextCellValue('Pompa air'),
        TextCellValue('Pompa nutrisi'),
      ]);

      final timeFormat = DateFormat('yyyy-MM-dd HH:mm');
      for (final reading in readings) {
        dataSheet.appendRow([
          TextCellValue(timeFormat.format(reading.timestamp)),
          DoubleCellValue(reading.temperature),
          DoubleCellValue(reading.humidity),
          DoubleCellValue(reading.ph),
          DoubleCellValue(reading.tds),
          DoubleCellValue(reading.turbidity),
          DoubleCellValue(reading.waterLevel),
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
      for (var column = 0; column < 11; column++) {
        dataSheet
                .cell(
                  CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0),
                )
                .cellStyle =
            headerStyle;
      }
      dataSheet.setColumnWidth(0, 18);
      for (var column = 1; column < 11; column++) {
        dataSheet.setColumnWidth(column, 15);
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
      }

      final infoSheet = excel['Info'];
      infoSheet.appendRow([TextCellValue('I-WILL Greenhouse')]);
      infoSheet.appendRow([
        TextCellValue('Sumber data'),
        TextCellValue(
          origin == DataOrigin.demo ? 'Data demo (simulasi lokal)' : 'REST API',
        ),
      ]);
      infoSheet.appendRow([
        TextCellValue('Rentang'),
        TextCellValue('${range.label} (${range.caption})'),
      ]);
      infoSheet.appendRow([
        TextCellValue('Dibuat'),
        TextCellValue(DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now())),
      ]);
      infoSheet.appendRow([
        TextCellValue('Jumlah pembacaan'),
        DoubleCellValue(readings.length.toDouble()),
      ]);
      if (origin == DataOrigin.demo) {
        infoSheet.appendRow([
          TextCellValue('Catatan'),
          TextCellValue(
            'Nilai sensor pada berkas ini adalah data demo, bukan pembacaan greenhouse nyata.',
          ),
        ]);
      }
      infoSheet.setColumnWidth(0, 20);
      infoSheet.setColumnWidth(1, 58);
      excel.setDefaultSheet('Data sensor');

      final bytes = excel.save();
      if (bytes == null || bytes.isEmpty) {
        throw const ExportException('Berkas Excel gagal dibuat.');
      }

      final directory = await getTemporaryDirectory();
      final fileName =
          'i-will-statistik-${range.name}-${Fmt.fileStamp(DateTime.now())}.xlsx';
      final file = File('${directory.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(bytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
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

      return ExportResult(fileName: fileName, path: file.path);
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
}
