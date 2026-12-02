
import 'dart:math' as math;

import 'models.dart';
import 'settings.dart';

// ============================================================
// GREENHOUSE DEMO DATA SOURCE
// ============================================================
//
// Seluruh data di file ini merupakan DATA SIMULASI.
//
// Digunakan untuk:
// - Empat sensor DHT22.
// - Sensor Lux Meter BH1750.
// - Monitoring kualitas air.
// - Monitoring level air.
// - Monitoring aktuator.
// - Riwayat pompa nutrisi.
// - Statistik dan grafik.
// - Pengujian aplikasi sebelum backend dan hardware aktif.
//
// Data simulasi tidak boleh dianggap sebagai data sensor aktual.
//
// ============================================================

class DemoDataSource {
  DemoDataSource({
    this.latency = const Duration(milliseconds: 260),
  });

  final Duration latency;

  // ==========================================================
  // LOAD GREENHOUSE SNAPSHOT
  // ==========================================================

  Future<GreenhouseSnapshot> loadSnapshot(
      AppSettings settings, {
        DateTime? now,
      }) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }

    final reference = now ?? DateTime.now();

    // Generate sensor history.
    final readings = readingsFor(
      StatsRange.today,
      settings.demoScenario,
      now: reference,
    );

    final latest = readings.isEmpty ? null : readings.last;

    final lastSeen = latest?.timestamp;

    // Generate nutrient pump activity history.
    final pumpLogs = pumpLogsFor(
      StatsRange.today,
      settings.demoScenario,
      now: reference,
    );

    return GreenhouseSnapshot(
      node: NodeInfo(
        id: settings.selectedNodeId,
        online: true,
        lastSeen: lastSeen,
      ),
      latest: latest,
      history: readings,
      origin: DataOrigin.demo,
      fetchedAt: reference,
      pumpLogs: pumpLogs,
    );
  }

  // ==========================================================
  // LOAD STATISTICS
  // ==========================================================

  Future<StatsBundle> loadStatistics(
      AppSettings settings,
      StatsRange range, {
        DateTime? now,
      }) async {
    return loadStatisticsForScenario(
      range,
      settings.demoScenario,
      now: now,
    );
  }

  // ==========================================================
  // LOAD STATISTICS FOR SCENARIO
  // ==========================================================

  Future<StatsBundle> loadStatisticsForScenario(
      StatsRange range,
      DemoScenario scenario, {
        DateTime? now,
      }) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }

    final reference = now ?? DateTime.now();

    // Sensor readings.
    final readings = readingsFor(
      range,
      scenario,
      now: reference,
    );

    // Nutrient pump logs.
    final pumpLogs = pumpLogsFor(
      range,
      scenario,
      now: reference,
    );

    // Actuator usage.
    final usage = usageFor(
      range,
      scenario,
      now: reference,
    );

    return StatsBundle(
      readings: readings,
      loadedAt: reference,
      origin: DataOrigin.demo,
      usageMinutes: usage,
      pumpLogs: pumpLogs,
    );
  }

  // ==========================================================
  // LOAD WEATHER DATA
  // ==========================================================

  Future<WeatherData> loadWeather(
      AppSettings settings, {
        DateTime? now,
      }) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }

    final reference = now ?? DateTime.now();

    final hour = reference.hour + reference.minute / 60;

    final warmth = math.sin(
      (hour - 8) * math.pi / 12,
    );

    final (
    description,
    temperatureOffset,
    humidityOffset,
    ) = switch (settings.demoScenario) {
      DemoScenario.healthy => (
      'Cerah Berawan',
      0.0,
      0.0,
      ),
      DemoScenario.warning => (
      'Hujan Ringan',
      -1.8,
      9.0,
      ),
      DemoScenario.stale => (
      'Berawan',
      -0.4,
      3.0,
      ),
    };

    return WeatherData(
      location: 'Cikutra, Bandung',
      temperature: _round(
        27.2 + 2.1 * warmth + temperatureOffset,
        1,
      ),
      description: description,
      humidity: _round(
        70 - 3 * warmth + humidityOffset,
        0,
      ),
      windSpeed: _round(
        2.1 + 0.7 * math.sin(reference.hour / 3.2),
        1,
      ),
      windDirection: 'Timur Laut',
      observedAt: reference,
      origin: DataOrigin.demo,
    );
  }

  // ==========================================================
  // GENERATE SENSOR HISTORY
  // ==========================================================

  List<SensorReading> readingsFor(
      StatsRange range,
      DemoScenario scenario, {
        DateTime? now,
      }) {
    final reference = now ?? DateTime.now();

    // Stale scenario simulates old sensor data.
    final end = scenario == DemoScenario.stale
        ? reference.subtract(const Duration(minutes: 22))
        : reference;

    final span = switch (range) {
      StatsRange.today => const Duration(hours: 24),
      StatsRange.week => const Duration(days: 7),
      StatsRange.month => const Duration(days: 30),
    };

    final step = switch (range) {
      StatsRange.today => const Duration(minutes: 5),
      StatsRange.week => const Duration(minutes: 30),
      StatsRange.month => const Duration(hours: 2),
    };

    final start = end.subtract(span);

    final count = span.inMinutes ~/ step.inMinutes;

    final warning = scenario == DemoScenario.warning;

    final actuators = _demoActuators(scenario);

    final result = <SensorReading>[];

    for (var index = 0; index <= count; index++) {
      final timestamp = start.add(step * index);

      // ------------------------------------------------------
      // TIME CALCULATIONS
      // ------------------------------------------------------

      final hour = timestamp.hour + timestamp.minute / 60;

      final hours =
          timestamp.millisecondsSinceEpoch / 3600000;

      final warmth = math.sin(
        (hour - 8) * math.pi / 12,
      );

      final slow = math.sin(hours / 11);

      final drift = math.sin(hours / 7.3);

      // ------------------------------------------------------
      // MAIN SENSOR VALUES
      // ------------------------------------------------------

      final temperature = 25.4 +
          3.6 * warmth +
          0.35 * math.sin(hours / 2.1);

      final humidity = 69 -
          9 * warmth +
          1.2 * math.sin(hours / 3.4);

      final ph = 6.35 +
          0.17 * drift +
          0.04 * math.sin(hours / 1.7);

      final tds = 860 +
          65 * slow +
          12 * math.sin(hours / 2.3);

      final turbidity = 4.2 +
          1.0 * math.sin(hours / 9) +
          0.22 * math.sin(hours / 1.3);

      final water = 58 +
          4 * math.sin(hours / 19);

      // ------------------------------------------------------
      // FOUR DHT22 SENSORS
      // ------------------------------------------------------

      final dhtReadings = _demoDhtReadings(
        timestamp: timestamp,
        baseTemperature: temperature,
        baseHumidity: humidity,
        warning: warning,
      );

      // ------------------------------------------------------
      // LUX METER BH1750
      // ------------------------------------------------------

      final luxReading = _demoLuxReading(
        timestamp: timestamp,
        warning: warning,
      );

      // ------------------------------------------------------
      // BUILD SENSOR READING
      // ------------------------------------------------------

      result.add(
        SensorReading(
          timestamp: timestamp,

          // Main temperature.
          temperature: _round(
            temperature + (warning ? 7.0 : 0.0),
            1,
          ),

          // Main humidity.
          humidity: _round(
            humidity + (warning ? -32.0 : 0.0),
            0,
          ),

          // Water quality.
          ph: _round(
            ph + (warning ? 1.6 : 0.0),
            1,
          ),

          tds: _round(
            tds + (warning ? 850.0 : 0.0),
            0,
          ),

          turbidity: _round(
            turbidity + (warning ? 15.0 : 0.0),
            1,
          ),

          // Water level.
          waterLevel: _round(
            water + (warning ? -23.0 : 0.0),
            0,
          ),

          // Individual DHT22 sensor data.
          dhtSensors: dhtReadings,

          // BH1750 light intensity.
          luxMeter: luxReading,

          // Actuator states.
          actuators: actuators,
        ),
      );
    }

    return result;
  }

  // ==========================================================
  // GENERATE FOUR DHT22 READINGS
  // ==========================================================

  List<DhtSensorReading> _demoDhtReadings({
    required DateTime timestamp,
    required double baseTemperature,
    required double baseHumidity,
    required bool warning,
  }) {
    // Each DHT22 has a slightly different simulated reading.
    //
    // DHT_01: Reference sensor.
    // DHT_02: Temperature +0.4 °C.
    // DHT_03: Temperature -0.3 °C.
    // DHT_04: Temperature +0.6 °C.
    //
    // Total configured DHT22 sensors: 4.

    const temperatureOffsets = [
      0.0,
      0.4,
      -0.3,
      0.6,
    ];

    const humidityOffsets = [
      0.0,
      -2.0,
      1.0,
      -3.0,
    ];

    final readings = <DhtSensorReading>[];

    // Uses the four configured IDs from models.dart.
    final sensorIds = DhtSensorIds.all;

    for (var index = 0;
    index < sensorIds.length;
    index++) {
      final sensorId = sensorIds[index];

      final temperature = baseTemperature +
          temperatureOffsets[index] +
          (warning ? 7.0 : 0.0);

      final humidity = baseHumidity +
          humidityOffsets[index] -
          (warning ? 32.0 : 0.0);

      readings.add(
        DhtSensorReading(
          sensorId: sensorId,
          temperature: _round(temperature, 1),
          humidity: _round(humidity, 0),
          timestamp: timestamp,
          online: true,
        ),
      );
    }

    return readings;
  }

  // ==========================================================
  // GENERATE LUX METER READING
  // ==========================================================

  LuxMeterReading _demoLuxReading({
    required DateTime timestamp,
    required bool warning,
  }) {
    final hour = timestamp.hour + timestamp.minute / 60;

    // Simulated daylight curve.
    // Light intensity increases during the day
    // and decreases at night.

    final daylight = math.max(
      0.0,
      math.sin(
        (hour - 6) * math.pi / 12,
      ),
    );

    var lux = 80.0 + (750.0 * daylight);

    // Warning scenario simulates lower light intensity.
    if (warning) {
      lux *= 0.55;
    }

    return LuxMeterReading(
      sensorId: 'LUX_01',
      lux: _round(lux, 0),
      timestamp: timestamp,
      online: true,
    );
  }

  // ==========================================================
  // GENERATE NUTRIENT PUMP ACTIVITY LOGS
  // ==========================================================

  List<NutrientPumpLog> pumpLogsFor(
      StatsRange range,
      DemoScenario scenario, {
        DateTime? now,
      }) {
    final reference = now ?? DateTime.now();

    final end = scenario == DemoScenario.stale
        ? reference.subtract(const Duration(minutes: 22))
        : reference;

    final span = switch (range) {
      StatsRange.today => const Duration(hours: 24),
      StatsRange.week => const Duration(days: 7),
      StatsRange.month => const Duration(days: 30),
    };

    final start = end.subtract(span);

    final startDate = DateTime(
      start.year,
      start.month,
      start.day,
    );

    final endDate = DateTime(
      end.year,
      end.month,
      end.day,
    );

    final result = <NutrientPumpLog>[];

    var currentDate = startDate;

    // --------------------------------------------------------
    // PUMP ACTIVATION SCHEDULES
    // --------------------------------------------------------
    //
    // Healthy / Stale:
    // 08:15, 13:00, 16:20
    //
    // Warning:
    // 08:15, 10:30, 13:45, 16:20
    //
    // All values below are simulated.

    while (!currentDate.isAfter(endDate)) {
      final schedules = scenario == DemoScenario.warning
          ? [
        (
        hour: 8,
        minute: 15,
        duration: 12,
        mode: NutrientPumpMode.automatic,
        ),
        (
        hour: 10,
        minute: 30,
        duration: 15,
        mode: NutrientPumpMode.automatic,
        ),
        (
        hour: 13,
        minute: 45,
        duration: 14,
        mode: NutrientPumpMode.automatic,
        ),
        (
        hour: 16,
        minute: 20,
        duration: 12,
        mode: NutrientPumpMode.manual,
        ),
      ]
          : [
        (
        hour: 8,
        minute: 15,
        duration: 12,
        mode: NutrientPumpMode.automatic,
        ),
        (
        hour: 13,
        minute: 0,
        duration: 15,
        mode: NutrientPumpMode.automatic,
        ),
        (
        hour: 16,
        minute: 20,
        duration: 10,
        mode: NutrientPumpMode.manual,
        ),
      ];

      for (final schedule in schedules) {
        final startedAt = DateTime(
          currentDate.year,
          currentDate.month,
          currentDate.day,
          schedule.hour,
          schedule.minute,
        );

        final stoppedAt = startedAt.add(
          Duration(seconds: schedule.duration),
        );

        // Exclude events outside the selected period.
        if (startedAt.isBefore(start) ||
            stoppedAt.isAfter(end)) {
          continue;
        }

        result.add(
          NutrientPumpLog(
            id: 'DEMO-PUMP-${startedAt.millisecondsSinceEpoch}',
            startedAt: startedAt,
            stoppedAt: stoppedAt,
            durationSeconds: schedule.duration,
            mode: schedule.mode,
            succeeded: true,
            message: schedule.mode ==
                NutrientPumpMode.automatic
                ? 'Simulasi pemberian nutrisi otomatis'
                : 'Simulasi aktivasi pompa manual',
          ),
        );
      }

      currentDate = currentDate.add(
        const Duration(days: 1),
      );
    }

    result.sort(
          (a, b) => a.startedAt.compareTo(b.startedAt),
    );

    return result;
  }

  // ==========================================================
  // ACTUATOR USAGE STATISTICS
  // ==========================================================

  Map<ActuatorId, int> usageFor(
      StatsRange range,
      DemoScenario scenario, {
        DateTime? now,
      }) {
    final factor = switch (range) {
      StatsRange.today => 1.0,
      StatsRange.week => 6.3,
      StatsRange.month => 27.0,
    };

    final warningBoost =
    scenario == DemoScenario.warning ? 1.6 : 1.0;

    // Simulated usage for existing actuators.
    final base = {
      ActuatorId.fan: 135.0 * warningBoost,
      ActuatorId.light: 270.0,
      ActuatorId.waterPump: 45.0 * warningBoost,
    };

    final result = <ActuatorId, int>{
      for (final entry in base.entries)
        entry.key: (entry.value * factor).round(),
    };

    // Nutrient pump usage is calculated from pump activity logs.
    // Duration is not independently generated.

    final pumpLogs = pumpLogsFor(
      range,
      scenario,
      now: now,
    );

    final totalPumpSeconds = pumpLogs.fold<int>(
      0,
          (total, log) =>
      total + (log.calculatedDurationSeconds ?? 0),
    );

    result[ActuatorId.nutrientPump] =
        (totalPumpSeconds / 60).round();

    return result;
  }

  // ==========================================================
  // DEMO ACTUATOR STATES
  // ==========================================================

  ActuatorStates _demoActuators(
      DemoScenario scenario,
      ) {
    if (scenario == DemoScenario.warning) {
      return const ActuatorStates(
        fan: true,
        light: true,
        waterPump: true,
        nutrientPump: false,
      );
    }

    return const ActuatorStates(
      light: true,
    );
  }

  // ==========================================================
  // ROUNDING HELPER
  // ==========================================================

  double _round(
      double value,
      int decimals,
      ) {
    final factor = math.pow(10, decimals);

    return (value * factor).round() / factor;
  }
}
