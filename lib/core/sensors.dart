
import 'package:flutter/material.dart';

// ============================================================
// SENSOR KIND
// ============================================================

enum SensorKind {
  temperature,
  humidity,
  ph,
  tds,
  turbidity,
  lux,
  waterLevel,
}

// ============================================================
// SENSOR STATUS
// ============================================================

enum SensorStatus {
  normal,
  warning,
  unknown,
}

// ============================================================
// SENSOR SPECIFICATION
// ============================================================

class SensorSpec {
  const SensorSpec({
    required this.kind,
    required this.label,
    required this.subtitle,
    required this.unit,
    required this.icon,
    required this.normalMin,
    required this.normalMax,
    required this.scaleMin,
    required this.scaleMax,
    required this.decimals,
    required this.description,
    this.thresholdEnabled = true,
  });

  final SensorKind kind;

  final String label;

  final String subtitle;

  final String unit;

  final IconData icon;

  // Ambang batas nilai normal.
  final double normalMin;

  final double normalMax;

  // Skala visualisasi progress.
  final double scaleMin;

  final double scaleMax;

  final int decimals;

  final String description;

  // false jika ambang batas belum ditentukan.
  final bool thresholdEnabled;
}

// ============================================================
// SENSOR DEFINITIONS
// ============================================================

abstract final class Sensors {
  // ----------------------------------------------------------
  // TEMPERATURE
  // ----------------------------------------------------------

  static const SensorSpec temperature = SensorSpec(
    kind: SensorKind.temperature,
    label: 'Suhu DHT22 1',
    subtitle: 'DHT22 · Sensor 1',
    unit: '°C',
    icon: Icons.thermostat_rounded,
    normalMin: 22,
    normalMax: 30,
    scaleMin: 0,
    scaleMax: 50,
    decimals: 1,
    description: 'Suhu udara di dalam greenhouse.',
  );

  // ----------------------------------------------------------
  // HUMIDITY
  // ----------------------------------------------------------

  static const SensorSpec humidity = SensorSpec(
    kind: SensorKind.humidity,
    label: 'Kelembapan DHT22 1',
    subtitle: 'DHT22 · Sensor 1',
    unit: '%',
    icon: Icons.water_drop_outlined,
    normalMin: 60,
    normalMax: 80,
    scaleMin: 0,
    scaleMax: 100,
    decimals: 0,
    description:
    'Kelembapan relatif udara di dalam greenhouse.',
  );

  // ----------------------------------------------------------
  // PH
  // ----------------------------------------------------------

  static const SensorSpec ph = SensorSpec(
    kind: SensorKind.ph,
    label: 'pH Air',
    subtitle: 'Sensor pH',
    unit: 'pH',
    icon: Icons.science_outlined,
    normalMin: 5.5,
    normalMax: 7.5,
    scaleMin: 0,
    scaleMax: 14,
    decimals: 1,
    description: 'Tingkat keasaman air nutrisi.',
  );

  // ----------------------------------------------------------
  // TDS
  // ----------------------------------------------------------

  static const SensorSpec tds = SensorSpec(
    kind: SensorKind.tds,
    label: 'Nutrisi Air',
    subtitle: 'Sensor TDS',
    unit: 'ppm',
    icon: Icons.grain_rounded,
    normalMin: 500,
    normalMax: 1500,
    scaleMin: 0,
    scaleMax: 2000,
    decimals: 0,
    description:
    'Total padatan terlarut dalam air nutrisi.',
  );

  // ----------------------------------------------------------
  // TURBIDITY
  // ----------------------------------------------------------

  static const SensorSpec turbidity = SensorSpec(
    kind: SensorKind.turbidity,
    label: 'Kekeruhan',
    subtitle: 'Sensor Turbidity',
    unit: 'NTU',
    icon: Icons.blur_on_rounded,
    normalMin: 0,
    normalMax: 10,
    scaleMin: 0,
    scaleMax: 50,
    decimals: 1,
    description: 'Tingkat kekeruhan air pada tangki.',
  );

  // ----------------------------------------------------------
  // LUX METER BH1750
  // ----------------------------------------------------------

  static const SensorSpec lux = SensorSpec(
    kind: SensorKind.lux,
    label: 'Intensitas Cahaya',
    subtitle: 'Sensor BH1750',
    unit: 'lux',
    icon: Icons.light_mode_rounded,

    // Ambang batas ideal belum ditentukan.
    // Nilai 0 bukan berarti cahaya ideal hanya 0 lux.
    normalMin: 0,
    normalMax: 0,

    // Skala visualisasi sementara.
    // Sesuaikan berdasarkan hasil pengukuran aktual.
    scaleMin: 0,
    scaleMax: 50000,

    decimals: 0,

    description:
    'Intensitas cahaya di dalam greenhouse '
        'yang diukur menggunakan sensor Lux Meter BH1750.',

    // Status tetap unknown sampai threshold ditentukan.
    thresholdEnabled: false,
  );

  // ----------------------------------------------------------
  // WATER LEVEL
  // ----------------------------------------------------------

  static const SensorSpec waterLevel = SensorSpec(
    kind: SensorKind.waterLevel,
    label: 'Level Tangki',
    subtitle: 'Sensor Ultrasonik',
    unit: '%',
    icon: Icons.speed_rounded, // similar to speed icon
    normalMin: 40,
    normalMax: 100,
    scaleMin: 0,
    scaleMax: 100,
    decimals: 0,
    description: 'Level air pada tangki nutrisi.',
  );

  // ----------------------------------------------------------
  // ALL SENSORS
  // ----------------------------------------------------------

  static const List<SensorSpec> all = [
    temperature,
    humidity,
    ph,
    tds,
    turbidity,
    lux,
    waterLevel,
  ];

  // ----------------------------------------------------------
  // GET SENSOR SPECIFICATION
  // ----------------------------------------------------------

  static SensorSpec of(SensorKind kind) {
    return switch (kind) {
      SensorKind.temperature => temperature,
      SensorKind.humidity => humidity,
      SensorKind.ph => ph,
      SensorKind.tds => tds,
      SensorKind.turbidity => turbidity,
      SensorKind.lux => lux,
      SensorKind.waterLevel => waterLevel,
    };
  }
}

// ============================================================
// WATER LEVEL
// ============================================================

abstract final class WaterLevel {
  // Di bawah 40% dianggap kritis.
  static const double critical = 40.0;

  // Skala visualisasi level air.
  static const double scaleMin = 0.0;

  static const double scaleMax = 100.0;

  static bool isCritical(double value) {
    return value < critical;
  }
}

// ============================================================
// SENSOR STATUS EXTENSION
// ============================================================

extension SensorSpecStatus on SensorSpec {
  // ----------------------------------------------------------
  // CHECK SENSOR STATUS
  // ----------------------------------------------------------

  SensorStatus statusFor(double? value) {
    // Tidak ada pembacaan sensor.
    if (value == null || !value.isFinite) {
      return SensorStatus.unknown;
    }

    // Ambang batas belum dikonfigurasi.
    if (!thresholdEnabled) {
      return SensorStatus.unknown;
    }

    // Periksa rentang nilai normal.
    if (value < normalMin || value > normalMax) {
      return SensorStatus.warning;
    }

    return SensorStatus.normal;
  }

  // ----------------------------------------------------------
  // PROGRESS VALUE
  // ----------------------------------------------------------

  double progressFor(double? value) {
    if (value == null || !value.isFinite) {
      return 0.0;
    }

    if (scaleMax <= scaleMin) {
      return 0.0;
    }

    final progress =
        (value - scaleMin) / (scaleMax - scaleMin);

    return progress.clamp(0.0, 1.0).toDouble();
  }

  // ----------------------------------------------------------
  // NORMAL RANGE LABEL
  // ----------------------------------------------------------

  String rangeLabel() {
    if (!thresholdEnabled) {
      return 'Ambang batas belum ditentukan';
    }

    String format(double value) {
      if (value == value.roundToDouble()) {
        return value.toStringAsFixed(0);
      }

      return value.toStringAsFixed(decimals);
    }

    return '${format(normalMin)}-'
        '${format(normalMax)} $unit';
  }
}
