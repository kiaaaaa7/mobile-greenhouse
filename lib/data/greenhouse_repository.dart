
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'demo_data.dart';
import 'models.dart';
import 'settings.dart';

// ============================================================
// API EXCEPTION
// ============================================================

class GreenhouseApiException implements Exception {
  const GreenhouseApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

// ============================================================
// API CLIENT
// ============================================================

class ApiClient {
  ApiClient({
    required this.baseUrl,
    this.bmkgApiKey = '',
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String bmkgApiKey;
  final Duration timeout;
  final http.Client _client;

  void close() => _client.close();

  // ==========================================================
  // FETCH GREENHOUSE SNAPSHOT
  // ==========================================================

  Future<GreenhouseSnapshot> fetchSnapshot() async {
    final responses = await Future.wait([
      _get('/api/state'),
      _get(
        '/api/history',
        query: {
          'range': StatsRange.today.apiParam,
        },
      ),
    ]);

    final stateJson = responses[0];
    final historyJson = responses[1];

    // --------------------------------------------------------
    // NODE INFORMATION
    // --------------------------------------------------------

    final node = _parseNode(stateJson);

    // --------------------------------------------------------
    // LATEST SENSOR READING
    // --------------------------------------------------------

    final rawReading =
        stateJson['reading'] ??
            stateJson['latest'] ??
            stateJson;

    final readingJson = _asMap(rawReading);

    if (readingJson == null) {
      throw const GreenhouseApiException(
        'Data pembacaan sensor tidak ditemukan.',
      );
    }

    final latest = _parseReading(
      readingJson,
      fallback: stateJson,
    );

    // --------------------------------------------------------
    // ACTUATOR STATUS
    // --------------------------------------------------------

    final rawActuators =
        stateJson['actuators'] ??
            readingJson['actuators'];

    final actuators = _parseActuators(rawActuators);

    final reading = actuators == null
        ? latest
        : latest.copyWith(
      actuators: actuators,
    );

    // --------------------------------------------------------
    // SENSOR HISTORY
    // --------------------------------------------------------

    final history = _parseReadings(historyJson);

    // If the current reading has the same timestamp as
    // a history record, replace that record with the latest
    // snapshot so its DHT and Lux data are also preserved.

    final existingIndex = history.indexWhere(
          (item) => item.timestamp == reading.timestamp,
    );

    if (existingIndex >= 0) {
      history[existingIndex] = reading;
    } else {
      history.add(reading);
    }

    history.sort(
          (a, b) => a.timestamp.compareTo(b.timestamp),
    );

    // --------------------------------------------------------
    // PUMP ACTIVITY LOGS
    // --------------------------------------------------------

    final pumpLogs = _mergePumpLogs([
      ..._parsePumpLogs(
        _firstValue(
          stateJson,
          [
            'pump_logs',
            'pumpLogs',
            'nutrient_pump_logs',
            'nutrientPumpLogs',
            'pump_history',
          ],
        ),
      ),
      ..._parsePumpLogs(
        _firstValue(
          readingJson,
          [
            'pump_logs',
            'pumpLogs',
            'nutrient_pump_logs',
            'nutrientPumpLogs',
            'pump_history',
          ],
        ),
      ),
      ..._parsePumpLogs(
        _firstValue(
          historyJson,
          [
            'pump_logs',
            'pumpLogs',
            'nutrient_pump_logs',
            'nutrientPumpLogs',
            'pump_history',
          ],
        ),
      ),
    ]);

    // --------------------------------------------------------
    // BUILD SNAPSHOT
    // --------------------------------------------------------

    return GreenhouseSnapshot(
      node: node,
      latest: reading,
      history: history,
      origin: DataOrigin.api,
      fetchedAt: DateTime.now(),
      pumpLogs: pumpLogs,
    );
  }

  // ==========================================================
  // FETCH STATISTICS
  // ==========================================================

  Future<StatsBundle> fetchStatistics(
      StatsRange range,
      ) async {
    final json = await _get(
      '/api/history',
      query: {
        'range': range.apiParam,
      },
    );

    final readings = _parseReadings(json);

    final usage = _parseUsage(
      json['usage'] ?? json['usage_minutes'],
    );

    final pumpLogs = _parsePumpLogs(
      _firstValue(
        json,
        [
          'pump_logs',
          'pumpLogs',
          'nutrient_pump_logs',
          'nutrientPumpLogs',
          'pump_history',
        ],
      ),
    );

    return StatsBundle(
      readings: readings,
      loadedAt: DateTime.now(),
      origin: DataOrigin.api,
      usageMinutes: usage,
      pumpLogs: pumpLogs,
    );
  }

  // ==========================================================
  // FETCH WEATHER BMKG
  // ==========================================================

  Future<WeatherData> fetchWeather() async {
    final query = <String, String>{
      'adm4': '32.73.14.1002',
    };

    final headers = <String, String>{};

    if (bmkgApiKey.isNotEmpty) {
      headers['x-api-key'] = bmkgApiKey;
    }

    Uri uri;

    if (bmkgApiKey.isNotEmpty) {
      uri = Uri.parse(
        'https://use.apiindonesia.id/api/v1/cuaca',
      ).replace(
        queryParameters: query,
      );
    } else if (baseUrl.isNotEmpty) {
      uri = _uri(
        '/api/weather',
        query: query,
      );
    } else {
      uri = Uri.parse(
        'https://api.bmkg.go.id/publik/prakiraan-cuaca',
      ).replace(
        queryParameters: query,
      );
    }

    try {
      final response = await _client
          .get(
        uri,
        headers: headers.isEmpty ? null : headers,
      )
          .timeout(timeout);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw GreenhouseApiException(
          response.statusCode == 401 ||
              response.statusCode == 403
              ? 'Server menolak akses cuaca '
              '(kode ${response.statusCode}). '
              'Periksa kunci API BMKG.'
              : 'Server cuaca mengembalikan status '
              '${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (decoded is List) {
        final newest = _chooseNewestWeather(decoded);
        return _parseWeather(newest);
      }

      if (decoded is! Map<String, dynamic>) {
        throw const GreenhouseApiException(
          'Respons cuaca tidak sesuai format yang diharapkan.',
        );
      }

      if (decoded['is_success'] == false) {
        final message =
        decoded['message']?.toString().trim();

        throw GreenhouseApiException(
          message == null || message.isEmpty
              ? 'Permintaan cuaca BMKG gagal.'
              : message,
        );
      }

      return _parseWeather(decoded);
    } on TimeoutException {
      throw GreenhouseApiException(
        'Server cuaca tidak merespons dalam '
            '${timeout.inSeconds} detik.',
      );
    } on SocketException {
      throw GreenhouseApiException(
        'Tidak dapat terhubung ke ${uri.host} '
            'untuk memuat cuaca.',
      );
    } on http.ClientException {
      throw GreenhouseApiException(
        'Koneksi ke ${uri.host} terputus '
            'saat memuat cuaca.',
      );
    } on FormatException {
      throw const GreenhouseApiException(
        'Respons cuaca bukan JSON yang valid.',
      );
    }
  }

  // ==========================================================
  // ACTUATOR CONTROL
  // ==========================================================

  Future<void> setActuator(
      ActuatorId id,
      bool value,
      ) async {
    final uri = _uri('/api/actuator');

    try {
      final response = await _client
          .post(
        uri,
        headers: const {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'id': id.jsonKey,
          'on': value,
        }),
      )
          .timeout(timeout);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw GreenhouseApiException(
          'Server menolak perintah aktuator '
              '(kode ${response.statusCode}).',
        );
      }
    } on TimeoutException {
      throw const GreenhouseApiException(
        'Perintah aktuator melewati batas waktu. '
            'Periksa koneksi ke server.',
      );
    } on SocketException {
      throw const GreenhouseApiException(
        'Tidak dapat mengirim perintah. '
            'Periksa jaringan dan alamat server.',
      );
    } on http.ClientException {
      throw const GreenhouseApiException(
        'Koneksi ke server terputus '
            'saat mengirim perintah aktuator.',
      );
    }
  }

  // ==========================================================
  // HTTP GET
  // ==========================================================

  Future<Map<String, dynamic>> _get(
      String path, {
        Map<String, String>? query,
      }) async {
    final uri = _uri(
      path,
      query: query,
    );

    try {
      final response = await _client
          .get(uri)
          .timeout(timeout);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw GreenhouseApiException(
          response.statusCode == 401 ||
              response.statusCode == 403
              ? 'Server menolak akses '
              '(kode ${response.statusCode}). '
              'Periksa kunci API.'
              : 'Server mengembalikan status '
              '${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (decoded is! Map<String, dynamic>) {
        throw const GreenhouseApiException(
          'Respons server tidak sesuai format yang diharapkan.',
        );
      }

      return decoded;
    } on TimeoutException {
      throw GreenhouseApiException(
        'Server tidak merespons dalam '
            '${timeout.inSeconds} detik. '
            'Periksa koneksi dan base URL.',
      );
    } on SocketException {
      throw GreenhouseApiException(
        'Tidak dapat terhubung ke ${uri.host}. '
            'Periksa jaringan dan alamat server.',
      );
    } on http.ClientException {
      throw const GreenhouseApiException(
        'Koneksi ke server terputus saat memuat data.',
      );
    } on FormatException {
      throw const GreenhouseApiException(
        'Respons server bukan JSON yang valid.',
      );
    }
  }

  // ==========================================================
  // BUILD URL
  // ==========================================================

  Uri _uri(
      String endpoint, {
        Map<String, String>? query,
      }) {
    final base = Uri.parse(baseUrl);

    final joined =
        '${base.path}'
        '${endpoint.startsWith('/') ? endpoint : '/$endpoint'}';

    return base.replace(
      path: joined.replaceAll(RegExp(r'/+'), '/'),
      queryParameters: query,
    );
  }

  // ==========================================================
  // NODE PARSER
  // ==========================================================

  NodeInfo _parseNode(
      Map<String, dynamic> root,
      ) {
    final nodeJson = _asMap(root['node']) ?? {};

    final id = nodeJson['id']?.toString().trim() ?? '';

    if (id.isEmpty) {
      throw const GreenhouseApiException(
        'Respons server tidak memuat ID node.',
      );
    }

    final online = _optionalBool(
      nodeJson['online'],
    ) ?? false;

    final lastSeen = _optionalDate(
      nodeJson['last_seen'] ?? nodeJson['lastSeen'],
    );

    return NodeInfo(
      id: id,
      online: online,
      lastSeen: lastSeen,
    );
  }

  // ==========================================================
  // ACTUATOR PARSER
  // ==========================================================

  ActuatorStates? _parseActuators(dynamic raw) {
    final json = _asMap(raw);

    if (json == null) return null;

    return ActuatorStates.fromJson(json);
  }

  // ==========================================================
  // SENSOR READING PARSER
  // ==========================================================

  SensorReading _parseReading(
      Map<String, dynamic> json, {
        Map<String, dynamic>? fallback,
      }) {
    final timestamp = _optionalDate(
      json['timestamp'] ??
          json['time'] ??
          fallback?['timestamp'] ??
          fallback?['time'],
    );

    if (timestamp == null) {
      throw const GreenhouseApiException(
        'Pembacaan sensor tidak memiliki timestamp.',
      );
    }

    // --------------------------------------------------------
    // DHT22 DATA
    // --------------------------------------------------------

    final maps = <Map<String, dynamic>>[
      json,
    ];

    if (fallback != null) {
      maps.add(fallback);
    }

    final rawDht = _firstValueFromMaps(
      maps,
      [
        'dht_sensors',
        'dhtSensors',
        'dht_readings',
        'dhtReadings',
        'dht',
      ],
    );

    final dhtSensors = _parseDhtReadings(
      rawDht,
      fallbackTimestamp: timestamp,
    );

    // --------------------------------------------------------
    // LUX METER DATA
    // --------------------------------------------------------

    final rawLux = _firstValueFromMaps(
      maps,
      [
        'lux_meter',
        'luxMeter',
        'lux_reading',
        'luxReading',
        'light_intensity',
        'lightIntensity',
      ],
    );

    final luxMeter = _parseLuxMeter(
      rawLux,
      fallbackTimestamp: timestamp,
    );

    // --------------------------------------------------------
    // MAIN TEMPERATURE
    // --------------------------------------------------------

    double? mainTemperature = _optionalNumber(
      json,
      [
        'temperature',
        'suhu',
      ],
    );

    mainTemperature ??= _optionalNumber(
      fallback ?? {},
      [
        'temperature',
        'suhu',
      ],
    );

    // --------------------------------------------------------
    // MAIN HUMIDITY
    // --------------------------------------------------------

    double? mainHumidity = _optionalNumber(
      json,
      [
        'humidity',
        'kelembapan',
      ],
    );

    mainHumidity ??= _optionalNumber(
      fallback ?? {},
      [
        'humidity',
        'kelembapan',
      ],
    );

    // Use the first DHT reading as a compatibility fallback
    // when main temperature or humidity is not provided.

    if (dhtSensors.isNotEmpty) {
      mainTemperature ??= dhtSensors.first.temperature;
      mainHumidity ??= dhtSensors.first.humidity;
    }

    if (mainTemperature == null || mainHumidity == null) {
      throw const GreenhouseApiException(
        'Data suhu atau kelembapan tidak ditemukan.',
      );
    }

    // --------------------------------------------------------
    // WATER QUALITY SENSORS
    // --------------------------------------------------------

    final ph = _requiredNumber(
      json,
      fallback,
      [
        'ph',
        'ph_air',
      ],
    );

    final tds = _requiredNumber(
      json,
      fallback,
      [
        'tds',
        'ppm',
      ],
    );

    final turbidity = _requiredNumber(
      json,
      fallback,
      [
        'turbidity',
        'kekeruhan',
      ],
    );

    final waterLevel = _requiredNumber(
      json,
      fallback,
      [
        'water_level',
        'waterLevel',
        'level_air',
      ],
    );

    return SensorReading(
      timestamp: timestamp,
      temperature: mainTemperature,
      humidity: mainHumidity,
      ph: ph,
      tds: tds,
      turbidity: turbidity,
      waterLevel: waterLevel,
      dhtSensors: dhtSensors,
      luxMeter: luxMeter,
    );
  }

  // ==========================================================
  // PARSE FOUR CONFIGURED DHT22 SENSORS
  // ==========================================================

  List<DhtSensorReading> _parseDhtReadings(
      dynamic raw, {
        required DateTime fallbackTimestamp,
      }) {
    if (raw == null) return [];

    dynamic source = raw;

    final sourceMap = _asMap(source);

    if (sourceMap != null) {
      source = sourceMap['sensors'] ??
          sourceMap['readings'] ??
          sourceMap;
    }

    final items = <dynamic>[];

    if (source is List) {
      items.addAll(source);
    } else if (source is Map) {
      final map = _asMap(source)!;

      if (_containsAnyKey(
        map,
        [
          'sensor_id',
          'sensorId',
          'temperature',
          'suhu',
        ],
      )) {
        items.add(map);
      } else {
        for (final entry in map.entries) {
          final sensorMap = _asMap(entry.value);

          if (sensorMap == null) continue;

          items.add({
            ...sensorMap,
            'sensor_id': sensorMap['sensor_id'] ??
                sensorMap['sensorId'] ??
                entry.key,
          });
        }
      }
    } else {
      return [];
    }

    // Only these four IDs are valid in the current hardware setup.
    // Unknown IDs (including DHT_05) are ignored.
    final configuredIds = DhtSensorIds.all
        .map((id) => id.trim().toUpperCase())
        .toSet();

    final result = <DhtSensorReading>[];
    final seenIds = <String>{};

    for (var index = 0; index < items.length; index++) {
      final item = _asMap(items[index]);

      if (item == null) continue;

      final explicitSensorId = _firstString(
        item,
        [
          'sensor_id',
          'sensorId',
          'id',
          'name',
          'node_id',
        ],
      );

      // If the payload omits an ID, infer it only for the first four
      // positions. Never generate DHT_05 or another extra ID.
      final sensorId = explicitSensorId ??
          (index < DhtSensorIds.all.length
              ? DhtSensorIds.all[index]
              : null);

      if (sensorId == null) continue;

      final normalizedSensorId = sensorId.trim().toUpperCase();

      // Reject IDs outside DHT_01 through DHT_04.
      if (!configuredIds.contains(normalizedSensorId)) {
        continue;
      }

      // Check the sensor values before marking this ID as received.
      // A malformed item must not block a later valid entry.
      if (seenIds.contains(normalizedSensorId)) {
        continue;
      }

      final temperature = _optionalNumber(
        item,
        [
          'temperature',
          'temp',
          'suhu',
        ],
      );

      final humidity = _optionalNumber(
        item,
        [
          'humidity',
          'rh',
          'kelembapan',
        ],
      );

      if (temperature == null || humidity == null) {
        continue;
      }

      seenIds.add(normalizedSensorId);

      final timestamp = _optionalDate(
        item['timestamp'] ??
            item['time'] ??
            item['updated_at'],
      ) ?? fallbackTimestamp;

      final online = _optionalBool(
        item['online'],
      ) ?? true;

      result.add(
        DhtSensorReading(
          sensorId: normalizedSensorId,
          temperature: temperature,
          humidity: humidity,
          timestamp: timestamp,
          online: online,
        ),
      );
    }

    return result;
  }

  // ==========================================================
  // PARSE LUX METER
  // ==========================================================

  LuxMeterReading? _parseLuxMeter(
      dynamic raw, {
        required DateTime fallbackTimestamp,
      }) {
    if (raw == null) return null;

    // Support numeric response:
    // "lux_meter": 450

    if (raw is num || raw is String) {
      final value = raw is num
          ? raw.toDouble()
          : double.tryParse(
        raw.replaceAll(',', '.'),
      );

      if (value == null) return null;

      return LuxMeterReading(
        lux: value,
        timestamp: fallbackTimestamp,
      );
    }

    final json = _asMap(raw);

    if (json == null) return null;

    final lux = _optionalNumber(
      json,
      [
        'lux',
        'intensity',
        'light_intensity',
        'lightIntensity',
        'value',
      ],
    );

    if (lux == null) return null;

    final sensorId = _firstString(
      json,
      [
        'sensor_id',
        'sensorId',
        'id',
      ],
    ) ?? 'LUX_01';

    final timestamp = _optionalDate(
      json['timestamp'] ??
          json['time'] ??
          json['updated_at'],
    ) ?? fallbackTimestamp;

    final online = _optionalBool(
      json['online'],
    ) ?? true;

    return LuxMeterReading(
      sensorId: sensorId,
      lux: lux,
      timestamp: timestamp,
      online: online,
    );
  }

  // ==========================================================
  // PARSE SENSOR HISTORY
  // ==========================================================

  List<SensorReading> _parseReadings(
      Map<String, dynamic> root,
      ) {
    final raw =
        root['readings'] ??
            root['data'] ??
            root['history'];

    if (raw is! List) return [];

    final readings = <SensorReading>[];

    for (final item in raw) {
      final json = _asMap(item);

      if (json == null) continue;

      readings.add(
        _parseReading(json),
      );
    }

    readings.sort(
          (a, b) => a.timestamp.compareTo(b.timestamp),
    );

    return readings;
  }

  // ==========================================================
  // PARSE NUTRIENT PUMP LOGS
  // ==========================================================

  List<NutrientPumpLog> _parsePumpLogs(dynamic raw) {
    if (raw == null) return [];

    dynamic source = raw;

    final sourceMap = _asMap(source);

    if (sourceMap != null) {
      source = sourceMap['logs'] ??
          sourceMap['readings'] ??
          sourceMap['data'] ??
          sourceMap;
    }

    final items = <dynamic>[];

    if (source is List) {
      items.addAll(source);
    } else if (source is Map) {
      final map = _asMap(source)!;

      if (_containsAnyKey(
        map,
        [
          'started_at',
          'startedAt',
          'start_time',
          'timestamp',
        ],
      )) {
        items.add(map);
      } else {
        items.addAll(map.values);
      }
    } else {
      return [];
    }

    final result = <NutrientPumpLog>[];

    for (final item in items) {
      final json = _asMap(item);

      if (json == null) continue;

      // ------------------------------------------------------
      // START TIME
      // ------------------------------------------------------

      final startedAt = _optionalDate(
        json['started_at'] ??
            json['startedAt'] ??
            json['start_time'] ??
            json['startTime'] ??
            json['timestamp'] ??
            json['time'],
      );

      if (startedAt == null) continue;

      // ------------------------------------------------------
      // STOP TIME
      // ------------------------------------------------------

      final stoppedAt = _optionalDate(
        json['stopped_at'] ??
            json['stoppedAt'] ??
            json['stop_time'] ??
            json['stopTime'] ??
            json['ended_at'] ??
            json['endedAt'],
      );

      // ------------------------------------------------------
      // DURATION
      // ------------------------------------------------------

      final durationSeconds = _optionalInt(
        json,
        [
          'duration_seconds',
          'durationSeconds',
          'duration_sec',
          'duration',
        ],
      );

      // ------------------------------------------------------
      // PUMP MODE
      // ------------------------------------------------------

      final modeValue = (
          json['mode'] ??
              json['trigger'] ??
              json['activation_mode'] ??
              json['activationMode']
      )?.toString().toLowerCase();

      final mode = switch (modeValue) {
        'automatic' || 'auto' || 'otomatis' =>
        NutrientPumpMode.automatic,
        'manual' || 'manual_control' =>
        NutrientPumpMode.manual,
        _ => NutrientPumpMode.unknown,
      };

      // ------------------------------------------------------
      // SUCCESS STATUS
      // ------------------------------------------------------

      final succeeded = _optionalBool(
        json['succeeded'] ??
            json['success'] ??
            json['successful'],
      );

      // ------------------------------------------------------
      // LOG ID AND MESSAGE
      // ------------------------------------------------------

      final id = _firstString(
        json,
        [
          'id',
          'log_id',
          'logId',
        ],
      );

      final message = _firstString(
        json,
        [
          'message',
          'description',
          'note',
        ],
      );

      result.add(
        NutrientPumpLog(
          id: id,
          startedAt: startedAt,
          stoppedAt: stoppedAt,
          durationSeconds: durationSeconds,
          mode: mode,
          succeeded: succeeded,
          message: message,
        ),
      );
    }

    result.sort(
          (a, b) => a.startedAt.compareTo(b.startedAt),
    );

    return result;
  }

  // ==========================================================
  // REMOVE DUPLICATE PUMP LOGS
  // ==========================================================

  List<NutrientPumpLog> _mergePumpLogs(
      List<NutrientPumpLog> logs,
      ) {
    final unique = <String, NutrientPumpLog>{};

    for (final log in logs) {
      final key = log.id ??
          '${log.startedAt.toIso8601String()}_'
              '${log.mode.jsonKey}';

      unique[key] = log;
    }

    final result = unique.values.toList();

    result.sort(
          (a, b) => a.startedAt.compareTo(b.startedAt),
    );

    return result;
  }

  // ==========================================================
  // PARSE ACTUATOR USAGE
  // ==========================================================

  Map<ActuatorId, int>? _parseUsage(dynamic raw) {
    final json = _asMap(raw);

    if (json == null) return null;

    final result = <ActuatorId, int>{};

    for (final entry in json.entries) {
      ActuatorId id;

      try {
        id = ActuatorIdX.fromJson(entry.key);
      } on FormatException {
        continue;
      }

      final value = entry.value;

      if (value is num) {
        result[id] = value.round();
      } else if (value is String) {
        final parsed = int.tryParse(value);

        if (parsed != null) {
          result[id] = parsed;
        }
      }
    }

    return result.isEmpty ? null : result;
  }

  // ==========================================================
  // WEATHER PARSER
  // ==========================================================

  WeatherData _parseWeather(
      Map<String, dynamic> root,
      ) {
    final data = _findWeatherMap(root) ?? root;

    final location =
        _locationFrom(root['location']) ??
            _locationFrom(root['lokasi']) ??
            _locationFrom(data) ??
            _firstString(
              root,
              [
                'location',
                'lokasi',
                'city',
                'kota',
                'adm4_name',
                'region',
              ],
            ) ??
            _firstString(
              data,
              [
                'location',
                'lokasi',
                'city',
                'kota',
                'desa',
                'kotkab',
              ],
            ) ??
            'Cikutra, Bandung';

    final temperature = _optionalNumber(
      data,
      [
        'temperature',
        'temp',
        'suhu',
        't',
        'temperature_c',
      ],
    );

    if (temperature == null) {
      throw const GreenhouseApiException(
        'Data cuaca tidak memuat suhu udara.',
      );
    }

    final description = _firstString(
      data,
      [
        'description',
        'weather_desc',
        'desc',
        'cuaca',
        'weather',
        'condition',
      ],
    ) ?? 'Cuaca tidak tersedia';

    var windSpeed = _optionalNumber(
      data,
      [
        'wind_speed',
        'windSpeed',
        'kecepatan_angin',
        'ws',
      ],
    );

    var windDirection = _firstString(
      data,
      [
        'wind_direction',
        'windDirection',
        'arah_angin',
        'wd',
      ],
    );

    final wind = data['wind'];

    if (wind is Map) {
      final windMap = _asMap(wind) ?? {};

      windSpeed ??= _optionalNumber(
        windMap,
        [
          'speed',
          'kecepatan',
        ],
      );

      windDirection ??= _firstString(
        windMap,
        [
          'direction',
          'arah',
          'from',
        ],
      );
    }

    return WeatherData(
      location: location,
      temperature: temperature,
      description: description,
      humidity: _optionalNumber(
        data,
        [
          'humidity',
          'kelembapan',
          'rh',
          'humidity_percent',
          'hu',
        ],
      ),
      windSpeed: windSpeed,
      windDirection: windDirection,
      iconUrl: _resolveUrl(
        _firstString(
          data,
          [
            'icon',
            'icon_url',
            'iconUrl',
            'weather_icon',
            'image',
          ],
        ),
      ),
      observedAt: _optionalDate(
        data['observed_at'] ??
            data['observedAt'] ??
            data['timestamp'] ??
            data['time'] ??
            data['updated_at'] ??
            data['local_datetime'] ??
            data['datetime'],
      ),
      origin: DataOrigin.api,
    );
  }

  // ==========================================================
  // WEATHER LOCATION HELPER
  // ==========================================================

  String? _locationFrom(dynamic raw) {
    final map = _asMap(raw);

    if (map == null) return null;

    final village = map['desa']?.toString().trim();
    final city = map['kotkab']?.toString().trim();

    if (village == null || village.isEmpty) {
      return null;
    }

    if (city == null || city.isEmpty) {
      return village;
    }

    final shortCity = city.replaceFirst(
      RegExp(
        r'^(Kota|Kabupaten)\s+',
        caseSensitive: false,
      ),
      '',
    );

    return '$village, $shortCity';
  }

  // ==========================================================
  // RESOLVE WEATHER IMAGE URL
  // ==========================================================

  String? _resolveUrl(String? value) {
    if (value == null || value.isEmpty) return null;

    final uri = Uri.tryParse(value);

    if (uri == null) return null;

    if (uri.hasScheme) return value;

    return Uri.parse(baseUrl).resolve(value).toString();
  }

  // ==========================================================
  // FIND WEATHER MAP
  // ==========================================================

  Map<String, dynamic>? _findWeatherMap(
      dynamic value, [
        int depth = 0,
      ]) {
    if (depth > 5) return null;

    if (value is Map) {
      final map = _asMap(value) ?? {};

      const markers = {
        'temperature',
        'temp',
        'suhu',
        't',
        'weather_desc',
      };

      if (map.keys.any(markers.contains)) {
        return map;
      }

      for (final item in map.values) {
        final found = _findWeatherMap(
          item,
          depth + 1,
        );

        if (found != null) return found;
      }
    } else if (value is List) {
      for (final item in value) {
        final found = _findWeatherMap(
          item,
          depth + 1,
        );

        if (found != null) return found;
      }
    }

    return null;
  }

  // ==========================================================
  // GENERAL JSON HELPERS
  // ==========================================================

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return value.map(
            (key, item) => MapEntry(
          key.toString(),
          item,
        ),
      );
    }

    return null;
  }

  Map<String, dynamic> _map(dynamic value) {
    final result = _asMap(value);

    if (result == null) {
      throw const GreenhouseApiException(
        'Respons server tidak sesuai format yang diharapkan.',
      );
    }

    return result;
  }

  // ==========================================================
  // GET FIRST AVAILABLE JSON VALUE
  // ==========================================================

  dynamic _firstValue(
      Map<String, dynamic> json,
      List<String> keys,
      ) {
    for (final key in keys) {
      if (json.containsKey(key) && json[key] != null) {
        return json[key];
      }
    }

    return null;
  }

  dynamic _firstValueFromMaps(
      List<Map<String, dynamic>> maps,
      List<String> keys,
      ) {
    for (final map in maps) {
      final value = _firstValue(map, keys);

      if (value != null) return value;
    }

    return null;
  }

  // ==========================================================
  // CHECK JSON KEYS
  // ==========================================================

  bool _containsAnyKey(
      Map<String, dynamic> json,
      List<String> keys,
      ) {
    return keys.any(json.containsKey);
  }

  // ==========================================================
  // OPTIONAL NUMBER
  // ==========================================================

  double? _optionalNumber(
      Map<String, dynamic> json,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = json[key];

      if (value is num) {
        return value.toDouble();
      }

      if (value is String) {
        final parsed = double.tryParse(
          value.replaceAll(',', '.'),
        );

        if (parsed != null) return parsed;
      }
    }

    return null;
  }

  // ==========================================================
  // REQUIRED NUMBER
  // ==========================================================

  double _requiredNumber(
      Map<String, dynamic> json,
      Map<String, dynamic>? fallback,
      List<String> keys,
      ) {
    final value = _optionalNumber(json, keys) ??
        _optionalNumber(fallback ?? {}, keys);

    if (value == null) {
      throw GreenhouseApiException(
        'Field ${keys.first} tidak ditemukan '
            'pada pembacaan sensor.',
      );
    }

    return value;
  }

  // ==========================================================
  // OPTIONAL INTEGER
  // ==========================================================

  int? _optionalInt(
      Map<String, dynamic> json,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = json[key];

      if (value is num) {
        return value.round();
      }

      if (value is String) {
        final parsed = int.tryParse(value);

        if (parsed != null) return parsed;
      }
    }

    return null;
  }

  // ==========================================================
  // OPTIONAL BOOLEAN
  // ==========================================================

  bool? _optionalBool(dynamic value) {
    if (value is bool) return value;

    if (value is num) return value != 0;

    if (value is String) {
      switch (value.toLowerCase().trim()) {
        case 'true':
        case '1':
        case 'online':
        case 'success':
        case 'succeeded':
          return true;

        case 'false':
        case '0':
        case 'offline':
        case 'failed':
          return false;
      }
    }

    return null;
  }

  // ==========================================================
  // FIRST STRING
  // ==========================================================

  String? _firstString(
      Map<String, dynamic> json,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = json[key];

      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }

      if (value is Map) {
        final nested = _asMap(value) ?? {};

        for (final nestedKey in [
          'name',
          'label',
          'description',
          'desc',
          'city',
          'kota',
          'lokasi',
          'text',
        ]) {
          final nestedValue = nested[nestedKey];

          if (nestedValue is String &&
              nestedValue.trim().isNotEmpty) {
            return nestedValue.trim();
          }
        }
      }
    }

    return null;
  }

  // ==========================================================
  // DATE PARSER
  // ==========================================================

  DateTime? _optionalDate(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      final millis = value > 100000000000
          ? value.toInt()
          : value.toInt() * 1000;

      return DateTime.fromMillisecondsSinceEpoch(
        millis,
      ).toLocal();
    }

    if (value is String) {
      final parsed = DateTime.tryParse(value);

      return parsed?.toLocal();
    }

    return null;
  }

  // ==========================================================
  // WEATHER LIST HELPER
  // ==========================================================

  Map<String, dynamic> _chooseNewestWeather(
      dynamic decoded,
      ) {
    if (decoded is List && decoded.isNotEmpty) {
      Map<String, dynamic>? newest;
      DateTime? newestTime;

      for (final item in decoded) {
        final map = _asMap(item);

        if (map == null) continue;

        final time = _optionalDate(
          map['local_datetime'] ??
              map['datetime'] ??
              map['time'],
        );

        if (time != null) {
          if (newestTime == null ||
              time.isAfter(newestTime)) {
            newestTime = time;
            newest = map;
          }
        } else {
          newest ??= map;
        }
      }

      return newest ?? {'data': decoded};
    }

    return _map(decoded);
  }
}

// ============================================================
// GREENHOUSE REPOSITORY
// ============================================================

abstract class GreenhouseRepository {
  Future<GreenhouseSnapshot> loadSnapshot();

  Future<StatsBundle> loadStatistics(
      StatsRange range,
      );

  Future<WeatherData> loadWeather();

  Future<void> setActuator(
      ActuatorId id,
      bool value,
      );

  void dispose();
}

// ============================================================
// DEMO REPOSITORY
// ============================================================

class DemoRepository extends GreenhouseRepository {
  DemoRepository({
    required this.settings,
    required this.source,
  });

  final AppSettings settings;
  final DemoDataSource source;

  @override
  Future<GreenhouseSnapshot> loadSnapshot() {
    return source.loadSnapshot(settings);
  }

  @override
  Future<StatsBundle> loadStatistics(
      StatsRange range,
      ) {
    return source.loadStatisticsForScenario(
      range,
      settings.demoScenario,
    );
  }

  @override
  Future<WeatherData> loadWeather() {
    return source.loadWeather(settings);
  }

  @override
  Future<void> setActuator(
      ActuatorId id,
      bool value,
      ) async {
    await Future<void>.delayed(
      const Duration(milliseconds: 140),
    );
  }

  @override
  void dispose() {}
}

// ============================================================
// API REPOSITORY
// ============================================================

class ApiRepository extends GreenhouseRepository {
  ApiRepository({
    required this.settings,
    http.Client? client,
  }) : _client = ApiClient(
    baseUrl: settings.normalizedApiBaseUrl,
    bmkgApiKey: settings.bmkgApiKey,
    client: client,
  );

  final AppSettings settings;
  final ApiClient _client;

  @override
  Future<GreenhouseSnapshot> loadSnapshot() {
    return _client.fetchSnapshot();
  }

  @override
  Future<StatsBundle> loadStatistics(
      StatsRange range,
      ) {
    return _client.fetchStatistics(range);
  }

  @override
  Future<WeatherData> loadWeather() {
    return _client.fetchWeather();
  }

  @override
  Future<void> setActuator(
      ActuatorId id,
      bool value,
      ) {
    return _client.setActuator(id, value);
  }

  @override
  void dispose() {
    _client.close();
  }
}

// ============================================================
// REPOSITORY FACTORY
// ============================================================

GreenhouseRepository createRepository(
    AppSettings settings, {
      DemoDataSource? demoSource,
      http.Client? client,
    }) {
  if (settings.mode == DataSourceMode.demo) {
    return DemoRepository(
      settings: settings,
      source: demoSource ?? DemoDataSource(),
    );
  }

  return ApiRepository(
    settings: settings,
    client: client,
  );
}
