
import '../core/sensors.dart';

// ============================================================
// DATA SOURCE
// ============================================================

enum DataOrigin {
  demo,
  api,
}

// ============================================================
// STATISTICS RANGE
// ============================================================

enum StatsRange {
  today,
  week,
  month,
}

extension StatsRangeX on StatsRange {
  String get label => switch (this) {
    StatsRange.today => 'Hari ini',
    StatsRange.week => 'Minggu ini',
    StatsRange.month => 'Bulan ini',
  };

  String get apiParam => switch (this) {
    StatsRange.today => 'day',
    StatsRange.week => 'week',
    StatsRange.month => 'month',
  };

  String get caption => switch (this) {
    StatsRange.today => '24 jam terakhir',
    StatsRange.week => '7 hari terakhir',
    StatsRange.month => '30 hari terakhir',
  };
}

// ============================================================
// DHT22 IDENTIFIERS
// ============================================================

class DhtSensorIds {
  DhtSensorIds._();

  static const String dht01 = 'DHT_01';
  static const String dht02 = 'DHT_02';
  static const String dht03 = 'DHT_03';
  static const String dht04 = 'DHT_04';

  // Dipertahankan untuk kompatibilitas kode lama.
  // DHT_05 bukan bagian dari konfigurasi sensor aktif.
  static const String dht05 = 'DHT_05';

  // Empat sensor DHT22 yang benar-benar dikonfigurasi.
  static const List<String> all = [
    dht01,
    dht02,
    dht03,
    dht04,
  ];

  static bool contains(String sensorId) {
    return all.contains(
      sensorId.toUpperCase().trim(),
    );
  }
}

// ============================================================
// DHT22 READING
// ============================================================

class DhtSensorReading {
  const DhtSensorReading({
    required this.sensorId,
    required this.temperature,
    required this.humidity,
    required this.timestamp,
    this.online = true,
  });

  final String sensorId;
  final double temperature;
  final double humidity;
  final DateTime timestamp;
  final bool online;

  String get label => sensorId;

  String get temperatureUnit => '°C';

  String get humidityUnit => '%';

  bool get isOnline => online;
}

// ============================================================
// LUX METER READING
// ============================================================

class LuxMeterReading {
  const LuxMeterReading({
    this.sensorId = 'LUX_01',
    required this.lux,
    required this.timestamp,
    this.online = true,
  });

  final String sensorId;
  final double lux;
  final DateTime timestamp;
  final bool online;

  String get unit => 'lux';

  String get label => 'Intensitas Cahaya';

  bool get isOnline => online;
}

// ============================================================
// ACTUATOR IDENTIFIERS
// ============================================================

enum ActuatorId {
  fan,
  light,
  waterPump,
  nutrientPump,
}

extension ActuatorIdX on ActuatorId {
  String get jsonKey => switch (this) {
    ActuatorId.fan => 'fan',
    ActuatorId.light => 'light',
    ActuatorId.waterPump => 'water_pump',
    ActuatorId.nutrientPump => 'nutrient_pump',
  };

  String get label => switch (this) {
    ActuatorId.fan => 'Kipas',
    ActuatorId.light => 'Lampu',
    ActuatorId.waterPump => 'Pompa air',
    ActuatorId.nutrientPump => 'Pompa nutrisi',
  };

  static ActuatorId fromJson(String key) {
    return ActuatorId.values.firstWhere(
          (id) => id.jsonKey == key,
      orElse: () => throw FormatException(
        'Aktuator tidak dikenal: $key',
      ),
    );
  }
}

// ============================================================
// ACTUATOR STATES
// ============================================================

class ActuatorStates {
  const ActuatorStates({
    this.fan = false,
    this.light = false,
    this.waterPump = false,
    this.nutrientPump = false,
  });

  final bool fan;
  final bool light;
  final bool waterPump;
  final bool nutrientPump;

  bool valueOf(ActuatorId id) => switch (id) {
    ActuatorId.fan => fan,
    ActuatorId.light => light,
    ActuatorId.waterPump => waterPump,
    ActuatorId.nutrientPump => nutrientPump,
  };

  ActuatorStates withValue(
      ActuatorId id,
      bool value,
      ) {
    return ActuatorStates(
      fan: id == ActuatorId.fan ? value : fan,
      light: id == ActuatorId.light ? value : light,
      waterPump:
      id == ActuatorId.waterPump ? value : waterPump,
      nutrientPump:
      id == ActuatorId.nutrientPump ? value : nutrientPump,
    );
  }

  Map<String, bool> toJson() => {
    for (final id in ActuatorId.values)
      id.jsonKey: valueOf(id),
  };

  static ActuatorStates fromJson(
      Map<String, dynamic> json,
      ) {
    bool read(ActuatorId id) {
      final value = json[id.jsonKey];

      if (value is bool) return value;

      if (value is num) return value != 0;

      if (value is String) {
        return value.toLowerCase() == 'true' ||
            value == '1';
      }

      return false;
    }

    return ActuatorStates(
      fan: read(ActuatorId.fan),
      light: read(ActuatorId.light),
      waterPump: read(ActuatorId.waterPump),
      nutrientPump: read(ActuatorId.nutrientPump),
    );
  }
}

// ============================================================
// NUTRIENT PUMP MODE
// ============================================================

enum NutrientPumpMode {
  automatic,
  manual,
  unknown,
}

extension NutrientPumpModeX on NutrientPumpMode {
  String get label => switch (this) {
    NutrientPumpMode.automatic => 'Otomatis',
    NutrientPumpMode.manual => 'Manual',
    NutrientPumpMode.unknown => 'Tidak diketahui',
  };

  String get jsonKey => switch (this) {
    NutrientPumpMode.automatic => 'automatic',
    NutrientPumpMode.manual => 'manual',
    NutrientPumpMode.unknown => 'unknown',
  };

  static NutrientPumpMode fromJson(String? value) {
    return NutrientPumpMode.values.firstWhere(
          (mode) => mode.jsonKey == value?.toLowerCase(),
      orElse: () => NutrientPumpMode.unknown,
    );
  }
}

// ============================================================
// NUTRIENT PUMP LOG
// ============================================================

class NutrientPumpLog {
  const NutrientPumpLog({
    this.id,
    required this.startedAt,
    this.stoppedAt,
    this.durationSeconds,
    this.mode = NutrientPumpMode.unknown,
    this.succeeded,
    this.message,
  });

  final String? id;
  final DateTime startedAt;
  final DateTime? stoppedAt;
  final int? durationSeconds;
  final NutrientPumpMode mode;
  final bool? succeeded;
  final String? message;

  // Pompa masih berjalan jika belum memiliki waktu berhenti.
  bool get isRunning => stoppedAt == null;

  // Menghitung durasi aktivasi pompa.
  int? get calculatedDurationSeconds {
    if (durationSeconds != null) {
      return durationSeconds! < 0
          ? 0
          : durationSeconds;
    }

    if (stoppedAt == null) return null;

    final difference =
        stoppedAt!.difference(startedAt).inSeconds;

    return difference < 0 ? 0 : difference;
  }

  double? get durationMinutes {
    final seconds = calculatedDurationSeconds;

    if (seconds == null) return null;

    return seconds / 60;
  }

  String get modeLabel => mode.label;
}

// ============================================================
// NODE INFORMATION
// ============================================================

class NodeInfo {
  const NodeInfo({
    required this.id,
    required this.online,
    this.lastSeen,
  });

  final String id;
  final bool online;
  final DateTime? lastSeen;

  bool get isOnline => online;

  String get statusLabel => online ? 'Online' : 'Offline';
}

// ============================================================
// WEATHER DATA
// ============================================================

class WeatherData {
  const WeatherData({
    required this.location,
    required this.temperature,
    required this.description,
    this.humidity,
    this.windSpeed,
    this.windDirection,
    this.iconUrl,
    this.observedAt,
    this.origin = DataOrigin.demo,
  });

  final String location;
  final double temperature;
  final String description;
  final double? humidity;
  final double? windSpeed;
  final String? windDirection;
  final String? iconUrl;
  final DateTime? observedAt;
  final DataOrigin origin;

  bool get isDemo => origin == DataOrigin.demo;
}

// ============================================================
// SENSOR READING
// ============================================================

class SensorReading {
  const SensorReading({
    required this.timestamp,

    // Data sensor utama.
    required this.temperature,
    required this.humidity,
    required this.ph,
    required this.tds,
    required this.turbidity,
    required this.waterLevel,

    // Status aktuator.
    this.actuators = const ActuatorStates(),

    // Pembacaan individual DHT22.
    this.dhtSensors = const [],

    // Pembacaan BH1750.
    this.luxMeter,
  });

  final DateTime timestamp;

  // ----------------------------------------------------------
  // MAIN SENSOR VALUES
  // ----------------------------------------------------------

  final double temperature;
  final double humidity;

  // ----------------------------------------------------------
  // WATER QUALITY VALUES
  // ----------------------------------------------------------

  final double ph;
  final double tds;
  final double turbidity;
  final double waterLevel;

  // ----------------------------------------------------------
  // ACTUATOR STATUS
  // ----------------------------------------------------------

  final ActuatorStates actuators;

  // ----------------------------------------------------------
  // INDIVIDUAL DHT22 READINGS
  // ----------------------------------------------------------

  final List<DhtSensorReading> dhtSensors;

  // ----------------------------------------------------------
  // BH1750 LIGHT INTENSITY
  // ----------------------------------------------------------

  final LuxMeterReading? luxMeter;

  // ==========================================================
  // DHT SENSOR HELPERS
  // ==========================================================

  DhtSensorReading? dhtById(String sensorId) {
    final normalizedId = sensorId.trim().toUpperCase();

    for (final sensor in dhtSensors) {
      if (sensor.sensorId.trim().toUpperCase() ==
          normalizedId) {
        return sensor;
      }
    }

    return null;
  }

  List<DhtSensorReading> get onlineDhtSensors {
    return dhtSensors
        .where((sensor) => sensor.online)
        .toList(growable: false);
  }

  int get onlineDhtCount => onlineDhtSensors.length;

  int get totalDhtCount => dhtSensors.length;

  int get configuredDhtCount => DhtSensorIds.all.length;

  int get missingDhtCount {
    final receivedIds = dhtSensors
        .map((sensor) => sensor.sensorId.toUpperCase())
        .toSet();

    return DhtSensorIds.all
        .where((id) => !receivedIds.contains(id))
        .length;
  }

  // ==========================================================
  // LUX METER HELPERS
  // ==========================================================

  bool get isLuxMeterOnline => luxMeter?.online ?? false;

  // ==========================================================
  // SENSOR VALUE MAPPING
  // ==========================================================

  double valueOf(SensorKind kind) => switch (kind) {
    SensorKind.temperature => temperature,
    SensorKind.humidity => humidity,
    SensorKind.ph => ph,
    SensorKind.tds => tds,
    SensorKind.turbidity => turbidity,
    SensorKind.lux => luxMeter?.lux ?? 0.0,
  };

  // ==========================================================
  // COPY WITH
  // ==========================================================

  SensorReading copyWith({
    ActuatorStates? actuators,
    List<DhtSensorReading>? dhtSensors,
    LuxMeterReading? luxMeter,
    bool clearLuxMeter = false,
  }) {
    return SensorReading(
      timestamp: timestamp,
      temperature: temperature,
      humidity: humidity,
      ph: ph,
      tds: tds,
      turbidity: turbidity,
      waterLevel: waterLevel,
      actuators: actuators ?? this.actuators,
      dhtSensors: dhtSensors ?? this.dhtSensors,
      luxMeter:
      clearLuxMeter ? null : luxMeter ?? this.luxMeter,
    );
  }
}

// ============================================================
// STATISTICS BUNDLE
// ============================================================

class StatsBundle {
  const StatsBundle({
    required this.readings,
    required this.loadedAt,
    required this.origin,
    this.usageMinutes,
    this.pumpLogs = const [],
  });

  final List<SensorReading> readings;
  final DateTime loadedAt;
  final DataOrigin origin;
  final Map<ActuatorId, int>? usageMinutes;
  final List<NutrientPumpLog> pumpLogs;

  bool get isEmpty => readings.isEmpty;

  bool get hasData => readings.isNotEmpty;

  int get readingCount => readings.length;

  bool get isDemo => origin == DataOrigin.demo;

  // ==========================================================
  // PUMP ACTIVATION COUNT
  // ==========================================================

  int pumpActivationCountOn(DateTime date) {
    return pumpLogs.where((log) {
      return log.startedAt.year == date.year &&
          log.startedAt.month == date.month &&
          log.startedAt.day == date.day;
    }).length;
  }

  // ==========================================================
  // PUMP DURATION
  // ==========================================================

  int pumpDurationSecondsOn(DateTime date) {
    return pumpLogs
        .where((log) {
      return log.startedAt.year == date.year &&
          log.startedAt.month == date.month &&
          log.startedAt.day == date.day;
    })
        .fold<int>(
      0,
          (total, log) =>
      total + (log.calculatedDurationSeconds ?? 0),
    );
  }
}

// ============================================================
// GREENHOUSE SNAPSHOT
// ============================================================

class GreenhouseSnapshot {
  const GreenhouseSnapshot({
    required this.node,
    required this.latest,
    required this.history,
    required this.origin,
    required this.fetchedAt,
    this.pumpLogs = const [],
  });

  // Node ESP-NOW yang sedang dipilih.
  final NodeInfo node;

  // Data sensor paling baru.
  final SensorReading? latest;

  // Riwayat pembacaan sensor.
  final List<SensorReading> history;

  // Asal data: demo atau API.
  final DataOrigin origin;

  // Waktu snapshot diterima aplikasi.
  final DateTime fetchedAt;

  // Riwayat aktivitas pompa nutrisi.
  final List<NutrientPumpLog> pumpLogs;

  bool get isDemo => origin == DataOrigin.demo;

  bool get hasLatestReading => latest != null;

  int get readingCount => history.length;

  int get pumpLogCount => pumpLogs.length;

  // ==========================================================
  // PUMP ACTIVATION COUNT
  // ==========================================================

  int pumpActivationCountOn(DateTime date) {
    return pumpLogs.where((log) {
      return log.startedAt.year == date.year &&
          log.startedAt.month == date.month &&
          log.startedAt.day == date.day;
    }).length;
  }

  // ==========================================================
  // PUMP DURATION
  // ==========================================================

  int pumpDurationSecondsOn(DateTime date) {
    return pumpLogs
        .where((log) {
      return log.startedAt.year == date.year &&
          log.startedAt.month == date.month &&
          log.startedAt.day == date.day;
    })
        .fold<int>(
      0,
          (total, log) =>
      total + (log.calculatedDurationSeconds ?? 0),
    );
  }
}
