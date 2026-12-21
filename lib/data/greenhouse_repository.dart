import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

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
// HELPER: BARIS DATA AIR BERSAMA WAKTUNYA
// ============================================================

class _TimedRow {
  const _TimedRow(this.time, this.row);

  final DateTime time;
  final Map<String, dynamic> row;
}

// ============================================================
// API CLIENT - BACKWARD COMPATIBILITY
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

  void close() {
    _client.close();
  }

  // ==========================================================
  // FETCH GREENHOUSE SNAPSHOT
  // ==========================================================

  Future<GreenhouseSnapshot> fetchSnapshot() async {
    final responses = await Future.wait([
      _get('/api/state'),
      _get('/api/history', query: {'range': StatsRange.today.apiParam}),
    ]);

    final state = responses[0];
    final historyJson = responses[1];

    final nodeJson = _asMap(state['node']);

    if (nodeJson == null) {
      throw const GreenhouseApiException('Informasi node tidak ditemukan.');
    }

    final nodeId = nodeJson['id']?.toString() ?? '';

    if (nodeId.isEmpty) {
      throw const GreenhouseApiException('ID node tidak ditemukan.');
    }

    final node = NodeInfo(
      id: nodeId,
      online: _bool(nodeJson['online']) ?? false,
      lastSeen: _date(nodeJson['last_seen'] ?? nodeJson['lastSeen']),
    );

    final rawReading = state['reading'] ?? state['latest'] ?? state;
    final readingJson = _asMap(rawReading);

    if (readingJson == null) {
      throw const GreenhouseApiException(
        'Data pembacaan sensor tidak ditemukan.',
      );
    }

    final latest = _parseReading(readingJson, fallback: state);

    final rawActuators = state['actuators'] ?? readingJson['actuators'];
    final actuatorStates = _parseActuators(rawActuators);

    final reading = actuatorStates == null
        ? latest
        : latest.copyWith(actuators: actuatorStates);

    final history = _parseReadings(historyJson);

    if (history.isEmpty) {
      history.add(reading);
    } else {
      final index = history.indexWhere(
        (item) => item.timestamp == reading.timestamp,
      );

      if (index >= 0) {
        history[index] = reading;
      } else {
        history.add(reading);
      }
    }

    history.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final pumpLogs = _parsePumpLogs(
      state['pump_logs'] ??
          state['pumpLogs'] ??
          historyJson['pump_logs'] ??
          historyJson['pumpLogs'],
    );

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

  Future<StatsBundle> fetchStatistics(StatsRange range) async {
    final json = await _get('/api/history', query: {'range': range.apiParam});

    return StatsBundle(
      readings: _parseReadings(json),
      loadedAt: DateTime.now(),
      origin: DataOrigin.api,
      usageMinutes: _parseUsage(json['usage'] ?? json['usage_minutes']),
      pumpLogs: _parsePumpLogs(json['pump_logs'] ?? json['pumpLogs']),
    );
  }

  // ==========================================================
  // FETCH WEATHER
  // ==========================================================

  Future<WeatherData> fetchWeather() async {
    final query = {'adm4': '32.73.14.1002'};

    final headers = <String, String>{};

    late final Uri uri;

    if (bmkgApiKey.isNotEmpty) {
      headers['x-api-key'] = bmkgApiKey;

      uri = Uri.parse('https://use.apiindonesia.id/api/v1/cuaca')
          .replace(queryParameters: query);
    } else if (baseUrl.isNotEmpty) {
      uri = _uri('/api/weather', query: query);
    } else {
      uri = Uri.parse('https://api.bmkg.go.id/publik/prakiraan-cuaca')
          .replace(queryParameters: query);
    }

    try {
      final response = await _client
          .get(uri, headers: headers.isEmpty ? null : headers)
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GreenhouseApiException(
          'Server cuaca mengembalikan status ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final responseMap = _asMap(decoded);

      // API Indonesia dapat mengembalikan HTTP 200 untuk respons bisnis gagal.
      if (responseMap != null &&
          _bool(responseMap['is_success'] ?? responseMap['success']) == false) {
        throw GreenhouseApiException(
          _string(responseMap['message']) ?? 'Permintaan data cuaca gagal.',
        );
      }

      final weatherMap = _findWeatherMap(decoded);

      if (weatherMap == null) {
        throw const GreenhouseApiException('Data cuaca tidak ditemukan.');
      }

      final temperature = _number(
        weatherMap['temperature'] ??
            weatherMap['temperature_c'] ??
            weatherMap['temp'] ??
            weatherMap['suhu'] ??
            weatherMap['t'],
      );

      if (temperature == null) {
        throw const GreenhouseApiException('Data suhu cuaca tidak ditemukan.');
      }

      return WeatherData(
        location: _weatherLocation(decoded),
        temperature: temperature,
        description:
            _string(
              weatherMap['description'] ??
                  weatherMap['weather_desc'] ??
                  weatherMap['desc'] ??
                  weatherMap['cuaca'] ??
                  weatherMap['weather'],
            ) ??
            'Cuaca tidak tersedia',
        humidity: _number(
          weatherMap['humidity'] ??
              weatherMap['humidity_percent'] ??
              weatherMap['kelembapan'] ??
              weatherMap['rh'] ??
              weatherMap['hu'],
        ),
        windSpeed: _number(
          weatherMap['wind_speed'] ??
              weatherMap['windSpeed'] ??
              weatherMap['ws'],
        ),
        windDirection: _string(
          weatherMap['wind_direction'] ??
              weatherMap['windDirection'] ??
              weatherMap['wd'],
        ),
        iconUrl: _resolveWeatherIconUrl(
          weatherMap['icon'] ?? weatherMap['icon_url'] ?? weatherMap['image'],
        ),
        observedAt: _date(
          weatherMap['datetime'] ??
              weatherMap['observed_at'] ??
              weatherMap['local_datetime'] ??
              weatherMap['timestamp'] ??
              weatherMap['time'],
        ),
        origin: DataOrigin.api,
      );
    } on TimeoutException {
      throw GreenhouseApiException(
        'Server cuaca tidak merespons dalam ${timeout.inSeconds} detik.',
      );
    } on SocketException {
      throw const GreenhouseApiException(
        'Tidak dapat terhubung ke server cuaca.',
      );
    } on http.ClientException {
      throw const GreenhouseApiException('Koneksi ke server cuaca terputus.');
    } on FormatException {
      throw const GreenhouseApiException(
        'Respons cuaca bukan JSON yang valid.',
      );
    }
  }

  // ==========================================================
  // SET ACTUATOR
  // ==========================================================

  Future<void> setActuator(ActuatorId id, bool value) async {
    final uri = _uri('/api/actuator');

    try {
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'id': id.jsonKey, 'on': value}),
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GreenhouseApiException(
          'Server menolak perintah aktuator (kode ${response.statusCode}).',
        );
      }
    } on TimeoutException {
      throw const GreenhouseApiException(
        'Perintah aktuator melewati batas waktu.',
      );
    } on SocketException {
      throw const GreenhouseApiException(
        'Tidak dapat terhubung ke server aktuator.',
      );
    } on http.ClientException {
      throw const GreenhouseApiException(
        'Koneksi ke server aktuator terputus.',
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
    final uri = _uri(path, query: query);

    try {
      final response = await _client.get(uri).timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GreenhouseApiException(
          'Server mengembalikan status ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));

      final result = _asMap(decoded);

      if (result == null) {
        throw const GreenhouseApiException(
          'Format respons server tidak valid.',
        );
      }

      return result;
    } on TimeoutException {
      throw GreenhouseApiException(
        'Server tidak merespons dalam ${timeout.inSeconds} detik.',
      );
    } on SocketException {
      throw const GreenhouseApiException('Tidak dapat terhubung ke server.');
    } on http.ClientException {
      throw const GreenhouseApiException('Koneksi server terputus.');
    } on FormatException {
      throw const GreenhouseApiException(
        'Respons server bukan JSON yang valid.',
      );
    }
  }

  // ==========================================================
  // URL BUILDER
  // ==========================================================

  Uri _uri(String path, {Map<String, String>? query}) {
    final base = Uri.parse(baseUrl);

    final joined =
        '${base.path}'
        '${path.startsWith('/') ? path : '/$path'}';

    return base.replace(
      path: joined.replaceAll(RegExp(r'/+'), '/'),
      queryParameters: query,
    );
  }

  // ==========================================================
  // SENSOR READING PARSER
  // ==========================================================

  SensorReading _parseReading(
    Map<String, dynamic> json, {
    Map<String, dynamic>? fallback,
  }) {
    final timestamp = _date(
      json['timestamp'] ??
          json['time'] ??
          fallback?['timestamp'] ??
          fallback?['time'],
    );

    if (timestamp == null) {
      throw const GreenhouseApiException(
        'Timestamp pembacaan tidak ditemukan.',
      );
    }

    final temperature =
        _number(json['temperature'] ?? json['suhu']) ??
        _number(fallback?['temperature'] ?? fallback?['suhu']);

    final humidity =
        _number(json['humidity'] ?? json['kelembapan']) ??
        _number(fallback?['humidity'] ?? fallback?['kelembapan']);

    if (temperature == null || humidity == null) {
      throw const GreenhouseApiException(
        'Data suhu atau kelembapan tidak ditemukan.',
      );
    }

    final dhtSensors = _parseDht(
      json['dht_sensors'] ??
          json['dhtSensors'] ??
          json['dht_readings'] ??
          json['dhtReadings'] ??
          fallback?['dht_sensors'] ??
          fallback?['dhtSensors'],
      timestamp,
    );

    final luxMeter = _parseLux(
      json['lux_meter'] ??
          json['luxMeter'] ??
          fallback?['lux_meter'] ??
          fallback?['luxMeter'],
      timestamp,
    );

    return SensorReading(
      timestamp: timestamp,
      temperature: temperature,
      humidity: humidity,
      ph: _number(json['ph'] ?? fallback?['ph']) ?? double.nan,
      tds: _number(json['tds'] ?? fallback?['tds']) ?? double.nan,
      turbidity:
          _number(json['turbidity'] ?? fallback?['turbidity']) ?? double.nan,
      waterLevel:
          _number(
            json['water_level'] ??
                json['waterLevel'] ??
                fallback?['water_level'] ??
                fallback?['waterLevel'],
          ) ??
          double.nan,
      dhtSensors: dhtSensors,
      luxMeter: luxMeter,
    );
  }

  List<SensorReading> _parseReadings(Map<String, dynamic> json) {
    final raw = json['readings'] ?? json['data'] ?? json['history'];

    if (raw is! List) return [];

    final result = <SensorReading>[];

    for (final item in raw) {
      final map = _asMap(item);

      if (map == null) continue;

      try {
        result.add(_parseReading(map));
      } on GreenhouseApiException {
        continue;
      }
    }

    result.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return result;
  }

  // ==========================================================
  // DHT PARSER
  // ==========================================================

  List<DhtSensorReading> _parseDht(dynamic raw, DateTime fallbackTimestamp) {
    if (raw == null) return [];

    final result = <DhtSensorReading>[];

    final items = raw is List
        ? raw
        : raw is Map
        ? raw.entries.map((entry) {
            final map = _asMap(entry.value) ?? {};
            return {...map, 'sensor_id': map['sensor_id'] ?? entry.key};
          }).toList()
        : <dynamic>[];

    for (final item in items) {
      final map = _asMap(item);

      if (map == null) continue;

      final id = _string(
        map['sensor_id'] ?? map['sensorId'] ?? map['node_id'] ?? map['id'],
      );

      if (id == null || !DhtSensorIds.contains(id)) {
        continue;
      }

      final temperature = _number(
        map['temperature'] ?? map['temp'] ?? map['suhu'],
      );

      final humidity = _number(
        map['humidity'] ?? map['rh'] ?? map['kelembapan'],
      );

      if (temperature == null || humidity == null) {
        continue;
      }

      result.add(
        DhtSensorReading(
          sensorId: id.toUpperCase(),
          temperature: temperature,
          humidity: humidity,
          timestamp:
              _date(map['timestamp'] ?? map['recorded_at'] ?? map['time']) ??
              fallbackTimestamp,
          online: _bool(map['online']) ?? true,
        ),
      );
    }

    return result;
  }

  // ==========================================================
  // LUX PARSER
  // ==========================================================

  LuxMeterReading? _parseLux(dynamic raw, DateTime fallbackTimestamp) {
    if (raw == null) return null;

    if (raw is num || raw is String) {
      final value = _number(raw);

      if (value == null) return null;

      return LuxMeterReading(lux: value, timestamp: fallbackTimestamp);
    }

    final map = _asMap(raw);

    if (map == null) return null;

    final lux = _number(map['lux'] ?? map['intensity'] ?? map['value']);

    if (lux == null) return null;

    return LuxMeterReading(
      sensorId: _string(map['sensor_id'] ?? map['id']) ?? 'LUX_01',
      lux: lux,
      timestamp: _date(map['timestamp'] ?? map['time']) ?? fallbackTimestamp,
      online: _bool(map['online']) ?? true,
    );
  }

  // ==========================================================
  // ACTUATOR PARSER
  // ==========================================================

  ActuatorStates? _parseActuators(dynamic raw) {
    final map = _asMap(raw);

    if (map == null) return null;

    return ActuatorStates.fromJson(map);
  }

  // ==========================================================
  // PUMP LOG PARSER
  // ==========================================================

  List<NutrientPumpLog> _parsePumpLogs(dynamic raw) {
    if (raw is! List) return [];

    final result = <NutrientPumpLog>[];

    for (final item in raw) {
      final map = _asMap(item);

      if (map == null) continue;

      final startedAt = _date(
        map['started_at'] ??
            map['startedAt'] ??
            map['start_time'] ??
            map['timestamp'],
      );

      if (startedAt == null) continue;

      final stoppedAt = _date(
        map['stopped_at'] ?? map['stoppedAt'] ?? map['ended_at'],
      );

      final modeValue = _string(map['mode'])?.toLowerCase();

      final mode = switch (modeValue) {
        'automatic' || 'auto' || 'otomatis' => NutrientPumpMode.automatic,
        'manual' => NutrientPumpMode.manual,
        _ => NutrientPumpMode.unknown,
      };

      result.add(
        NutrientPumpLog(
          id: _string(map['id']),
          startedAt: startedAt,
          stoppedAt: stoppedAt,
          durationSeconds: _number(map['duration_seconds'] ?? map['duration'])
              ?.round(),
          mode: mode,
          succeeded: _bool(map['succeeded'] ?? map['success']),
          message: _string(map['message']),
        ),
      );
    }

    return result;
  }

  // ==========================================================
  // USAGE PARSER
  // ==========================================================

  Map<ActuatorId, int>? _parseUsage(dynamic raw) {
    final map = _asMap(raw);

    if (map == null) return null;

    final result = <ActuatorId, int>{};

    for (final entry in map.entries) {
      try {
        final id = ActuatorIdX.fromJson(entry.key);
        final value = _number(entry.value);

        if (value != null) {
          result[id] = value.round();
        }
      } on FormatException {
        continue;
      }
    }

    return result.isEmpty ? null : result;
  }

  // ==========================================================
  // WEATHER MAP FINDER
  // ==========================================================

  Map<String, dynamic>? _findWeatherMap(dynamic value, [int depth = 0]) {
    if (depth > 8) return null;

    if (value is Map) {
      final map = _asMap(value) ?? {};

      // Nama field berbeda antara API backend, API Indonesia, dan BMKG.
      const temperatureKeys = {
        'temperature',
        'temperature_c',
        'temp',
        'suhu',
        't',
      };

      if (map.keys.any(temperatureKeys.contains)) {
        return map;
      }

      // Tetap kembalikan objek cuaca agar payload tanpa suhu menghasilkan
      // pesan validasi suhu, bukan pesan "data cuaca tidak ditemukan".
      const weatherKeys = {
        'description',
        'weather_desc',
        'desc',
        'weather',
      };
      if (map.keys.any(weatherKeys.contains)) {
        return map;
      }

      for (final item in map.values) {
        final found = _findWeatherMap(item, depth + 1);

        if (found != null) return found;
      }
    }

    if (value is List) {
      for (final item in value) {
        final found = _findWeatherMap(item, depth + 1);

        if (found != null) return found;
      }
    }

    return null;
  }

  String _weatherLocation(dynamic value) {
    if (value is Map) {
      final map = _asMap(value) ?? {};
      final rawLocation = map['location'] ?? map['lokasi'];

      if (rawLocation is String) {
        final name = _string(rawLocation);
        if (name != null) return name;
      }

      final location = _asMap(rawLocation);

      if (location != null) {
        final name = _string(location['name']);
        if (name != null) return name;

        final village = _string(location['desa']);
        final city = _normalizeWeatherCity(_string(location['kotkab']));

        if (village != null && city != null) {
          return '$village, $city';
        }

        if (village != null) return village;
        if (city != null) return city;
      }

      for (final item in map.values) {
        final found = _weatherLocationOrNull(item);

        if (found != null) return found;
      }
    }

    if (value is List) {
      for (final item in value) {
        final found = _weatherLocationOrNull(item);
        if (found != null) return found;
      }
    }

    return 'Bandung';
  }

  String? _weatherLocationOrNull(dynamic value) {
    if (value is Map) {
      final map = _asMap(value) ?? {};

      final name = _string(map['name']);
      if (name != null && (name.contains(',') || name.contains('Bandung'))) {
        return name;
      }

      final village = _string(map['desa']);
      final city = _normalizeWeatherCity(_string(map['kotkab']));

      if (village != null && city != null) {
        return '$village, $city';
      }

      if (village != null) return village;
      if (city != null) return city;

      for (final item in map.values) {
        final found = _weatherLocationOrNull(item);

        if (found != null) return found;
      }
    }

    if (value is List) {
      for (final item in value) {
        final found = _weatherLocationOrNull(item);

        if (found != null) return found;
      }
    }

    return null;
  }

  String? _normalizeWeatherCity(String? city) {
    if (city == null) return null;

    return city.replaceFirst(
      RegExp(r'^(Kota|Kabupaten)\s+', caseSensitive: false),
      '',
    );
  }

  String? _resolveWeatherIconUrl(dynamic rawValue) {
    final value = _string(rawValue);
    if (value == null) return null;

    final uri = Uri.tryParse(value);
    if (uri == null) return value;

    // URL absolut dari BMKG/API Indonesia tidak boleh diubah.
    if (uri.hasScheme) return uri.toString();

    // Protocol-relative URL mengikuti HTTPS pada endpoint cuaca.
    if (value.startsWith('//')) return 'https:$value';

    // Backend greenhouse mengirim path relatif, misalnya /storage/icon.svg.
    final base = baseUrl.trim();
    if (base.isNotEmpty) {
      return Uri.parse(base).resolve(value).toString();
    }

    return value;
  }

  // ==========================================================
  // JSON HELPERS
  // ==========================================================

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }

    return null;
  }

  double? _number(dynamic value) {
    if (value is num) return value.toDouble();

    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.').trim());
    }

    return null;
  }

  String? _string(dynamic value) {
    if (value == null) return null;

    final text = value.toString().trim();

    return text.isEmpty ? null : text;
  }

  bool? _bool(dynamic value) {
    if (value is bool) return value;

    if (value is num) return value != 0;

    if (value is String) {
      switch (value.toLowerCase().trim()) {
        case 'true':
        case '1':
        case 'online':
        case 'success':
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

  DateTime? _date(dynamic value) {
    if (value is DateTime) return value.toLocal();

    if (value is num) {
      final millis = value > 100000000000
          ? value.toInt()
          : value.toInt() * 1000;

      return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true).toLocal();
    }

    if (value is String) {
      return DateTime.tryParse(value)?.toLocal();
    }

    return null;
  }
}

// ============================================================
// GREENHOUSE REPOSITORY
// ============================================================

abstract class GreenhouseRepository {
  Future<GreenhouseSnapshot> loadSnapshot();

  Future<StatsBundle> loadStatistics(StatsRange range);

  Future<WeatherData> loadWeather();

  Future<void> setActuator(ActuatorId id, bool value);

  void dispose();
}

// ============================================================
// DEMO REPOSITORY
// ============================================================

class DemoRepository extends GreenhouseRepository {
  DemoRepository({required this.settings, required this.source});

  final AppSettings settings;
  final DemoDataSource source;

  @override
  Future<GreenhouseSnapshot> loadSnapshot() {
    return source.loadSnapshot(settings);
  }

  @override
  Future<StatsBundle> loadStatistics(StatsRange range) {
    return source.loadStatisticsForScenario(range, settings.demoScenario);
  }

  @override
  Future<WeatherData> loadWeather() {
    return source.loadWeather(settings);
  }

  @override
  Future<void> setActuator(ActuatorId id, bool value) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
  }

  @override
  void dispose() {}
}

// ============================================================
// SUPABASE REPOSITORY
// ============================================================

class SupabaseRepository extends GreenhouseRepository {
  SupabaseRepository({required this.settings, http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client(),
      _ownsHttpClient = httpClient == null;

  final AppSettings settings;
  final http.Client _httpClient;
  final bool _ownsHttpClient;

  SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (_) {
      throw const GreenhouseApiException(
        'Supabase belum diinisialisasi. '
        'Periksa Supabase.initialize() di main.dart.',
      );
    }
  }

  // ==========================================================
  // SELECTED NODE
  // ==========================================================

  String get _selectedNodeId {
    final configured = settings.selectedNodeId.trim().toUpperCase();

    // Migrasi sementara dari ID lama ESP_01 ke DHT_01.
    if (!DhtSensorIds.contains(configured)) {
      return DhtSensorIds.dht01;
    }

    return configured;
  }

  // ==========================================================
  // SNAPSHOT
  // ==========================================================

  @override
  Future<GreenhouseSnapshot> loadSnapshot() async {
    try {
      final nodeId = _selectedNodeId;

      // ------------------------------------------------------
      // 1. AMBIL NODE YANG DIPILIH
      // ------------------------------------------------------

      final dynamic rawNode = await _supabase
          .from('dht_nodes')
          .select('node_id, mac_address, is_enabled, last_seen_at')
          .eq('node_id', nodeId)
          .maybeSingle();

      if (rawNode == null) {
        throw GreenhouseApiException(
          'Node $nodeId belum terdaftar di Supabase.',
        );
      }

      final nodeRow = _asMap(rawNode);

      if (nodeRow == null) {
        throw const GreenhouseApiException('Data node tidak sesuai format.');
      }

      if (nodeRow['is_enabled'] != true) {
        throw GreenhouseApiException('Node $nodeId sedang dinonaktifkan.');
      }

      final lastSeen = _parseDate(nodeRow['last_seen_at']);

      final node = NodeInfo(
        id: nodeId,
        online: _isNodeOnline(lastSeen),
        lastSeen: lastSeen,
      );

      // ------------------------------------------------------
      // 2. AMBIL RIWAYAT NODE TERPILIH
      // ------------------------------------------------------

      final since = DateTime.now().subtract(const Duration(hours: 24));

      final history = await _fetchReadings(
        nodeId: nodeId,
        since: since,
        dhtLimit: 2000,
      );

      // ------------------------------------------------------
      // 3. AMBIL DATA TERBARU KEEMPAT NODE DHT22
      // ------------------------------------------------------

      final allDhtSensors = await _fetchLatestDhtSensors();

      // ------------------------------------------------------
      // 4. GABUNGKAN DATA KEEMPAT NODE KE LATEST
      // ------------------------------------------------------

      SensorReading? latest;

      if (history.isNotEmpty) {
        latest = history.last.copyWith(dhtSensors: allDhtSensors);
      } else {
        // Gunakan pembacaan terakhir node terpilih,
        // meskipun usianya sudah lebih dari 24 jam.
        DhtSensorReading? selectedReading;

        for (final sensor in allDhtSensors) {
          if (sensor.sensorId == nodeId) {
            selectedReading = sensor;
            break;
          }
        }

        if (selectedReading != null) {
          latest = SensorReading(
            timestamp: selectedReading.timestamp,
            temperature: selectedReading.temperature,
            humidity: selectedReading.humidity,
            ph: double.nan,
            tds: double.nan,
            turbidity: double.nan,
            waterLevel: double.nan,
            dhtSensors: allDhtSensors,
          );
        }
      }

      // ------------------------------------------------------
      // 5. RETURN SNAPSHOT
      // ------------------------------------------------------

      return GreenhouseSnapshot(
        node: node,
        latest: latest,
        history: history,
        origin: DataOrigin.api,
        fetchedAt: DateTime.now(),
        pumpLogs: const [],
      );
    } on PostgrestException catch (error) {
      throw GreenhouseApiException(_databaseError(error));
    } on TimeoutException {
      throw const GreenhouseApiException(
        'Permintaan Supabase melewati batas waktu.',
      );
    } on SocketException {
      throw const GreenhouseApiException(
        'Tidak dapat terhubung ke Supabase. '
        'Periksa koneksi internet.',
      );
    }
  }

  // ==========================================================
  // FETCH LATEST READINGS FROM ALL FOUR DHT22 NODES
  // ==========================================================

  Future<List<DhtSensorReading>> _fetchLatestDhtSensors() async {
    // --------------------------------------------------------
    // 1. AMBIL STATUS SEMUA NODE
    // --------------------------------------------------------

    final dynamic rawNodeRows = await _supabase
        .from('dht_nodes')
        .select('node_id, is_enabled, last_seen_at');

    final nodeRows = _asMapList(rawNodeRows);

    final nodesById = <String, Map<String, dynamic>>{};

    for (final row in nodeRows) {
      final id = row['node_id']?.toString().trim().toUpperCase();

      if (id == null || !DhtSensorIds.all.contains(id)) {
        continue;
      }

      nodesById[id] = row;
    }

    // --------------------------------------------------------
    // 2. AMBIL DATA TERAKHIR DARI SETIAP NODE
    // --------------------------------------------------------

    final latestRows = await Future.wait<Map<String, dynamic>?>(
      DhtSensorIds.all.map((id) async {
        final dynamic raw = await _supabase
            .from('dht_readings')
            .select('id, node_id, temperature, humidity, recorded_at')
            .eq('node_id', id)
            .order('recorded_at', ascending: false)
            .limit(1);

        final rows = _asMapList(raw);

        if (rows.isEmpty) {
          return null;
        }

        return rows.first;
      }),
    );

    // --------------------------------------------------------
    // 3. BENTUK DATA DHT22
    // --------------------------------------------------------

    final result = <DhtSensorReading>[];

    for (var index = 0; index < DhtSensorIds.all.length; index++) {
      final id = DhtSensorIds.all[index];

      final readingRow = latestRows[index];

      if (readingRow == null) {
        continue;
      }

      final temperature = _parseNumber(readingRow['temperature']);

      final humidity = _parseNumber(readingRow['humidity']);

      final timestamp = _parseDate(readingRow['recorded_at']);

      if (temperature == null || humidity == null || timestamp == null) {
        continue;
      }

      // ------------------------------------------------------
      // 4. STATUS ONLINE/OFFLINE
      // ------------------------------------------------------

      final nodeRow = nodesById[id];

      final enabled = nodeRow?['is_enabled'] == true;

      final lastSeen = _parseDate(nodeRow?['last_seen_at']);

      final online = enabled && _isNodeOnline(lastSeen);

      // ------------------------------------------------------
      // 5. TAMBAHKAN SENSOR
      // ------------------------------------------------------

      result.add(
        DhtSensorReading(
          sensorId: id,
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
  // STATISTICS
  // ==========================================================

  @override
  Future<StatsBundle> loadStatistics(StatsRange range) async {
    try {
      final now = DateTime.now();

      final DateTime since = switch (range) {
        StatsRange.today => now.subtract(const Duration(hours: 24)),
        StatsRange.week => now.subtract(const Duration(days: 7)),
        StatsRange.month => now.subtract(const Duration(days: 30)),
      };

      final readings = await _fetchReadings(
        nodeId: _selectedNodeId,
        since: since,
        dhtLimit: 5000,
      );

      return StatsBundle(
        readings: readings,
        loadedAt: DateTime.now(),
        origin: DataOrigin.api,
        usageMinutes: null,
        pumpLogs: const [],
      );
    } on PostgrestException catch (error) {
      throw GreenhouseApiException(_databaseError(error));
    } on TimeoutException {
      throw const GreenhouseApiException(
        'Pengambilan statistik dari Supabase melewati batas waktu.',
      );
    } on SocketException {
      throw const GreenhouseApiException('Tidak dapat terhubung ke Supabase.');
    }
  }

  // ==========================================================
  // SHARED READING FETCH
  // ==========================================================

  /// Mengambil [dhtLimit] pembacaan TERBARU sejak [since], lalu
  /// mengembalikannya dalam urutan waktu naik.
  Future<List<SensorReading>> _fetchReadings({
    required String nodeId,
    required DateTime since,
    required int dhtLimit,
  }) async {
    final dynamic rawDhtRows = await _supabase
        .from('dht_readings')
        .select('id, node_id, temperature, humidity, recorded_at')
        .eq('node_id', nodeId)
        .gte('recorded_at', since.toUtc().toIso8601String())
        .order('recorded_at', ascending: false)
        .limit(dhtLimit);

    final dhtRows = _asMapList(rawDhtRows).reversed.toList();

    final waterRows = await _fetchWaterReadings(since);

    final actuators = await _fetchActuators();

    return _buildReadings(
      dhtRows: dhtRows,
      waterRows: waterRows,
      actuators: actuators,
    );
  }

  // ==========================================================
  // WATER SENSOR
  // ==========================================================

  /// Mengambil 5000 pembacaan air TERBARU sejak [since], urutan naik.
  Future<List<Map<String, dynamic>>> _fetchWaterReadings(DateTime since) async {
    final dynamic raw = await _supabase
        .from('water_sensor_readings')
        .select(
          'tds_ppm, tds_voltage, '
          'turbidity_ntu, turbidity_voltage, '
          'turbidity_status, '
          'tds_compensation_temp_c, recorded_at',
        )
        .gte('recorded_at', since.toUtc().toIso8601String())
        .order('recorded_at', ascending: false)
        .limit(5000);

    return _asMapList(raw).reversed.toList();
  }

  // ==========================================================
  // ACTUATORS
  // ==========================================================

  Future<ActuatorStates> _fetchActuators() async {
    final dynamic raw = await _supabase
        .from('actuators')
        .select('actuator_id, is_on');

    final rows = _asMapList(raw);

    var fan = false;
    var light = false;
    var waterPump = false;
    var nutrientPump = false;

    for (final row in rows) {
      final id = row['actuator_id']?.toString().trim().toUpperCase();

      final isOn = row['is_on'] == true;

      switch (id) {
        case 'FAN':
          fan = isOn;
          break;

        case 'LIGHT':
          light = isOn;
          break;

        case 'WATER_PUMP':
          waterPump = isOn;
          break;

        case 'NUTRIENT_PUMP':
          nutrientPump = isOn;
          break;
      }
    }

    return ActuatorStates(
      fan: fan,
      light: light,
      waterPump: waterPump,
      nutrientPump: nutrientPump,
    );
  }

  // ==========================================================
  // BUILD READINGS
  // ==========================================================

  List<SensorReading> _buildReadings({
    required List<Map<String, dynamic>> dhtRows,
    required List<Map<String, dynamic>> waterRows,
    required ActuatorStates actuators,
  }) {
    // Parse timestamp air sekali, lalu urutkan untuk pencarian biner.
    final waterEntries = <_TimedRow>[];

    for (final row in waterRows) {
      final time = _parseDate(row['recorded_at']);

      if (time != null) {
        waterEntries.add(_TimedRow(time, row));
      }
    }

    waterEntries.sort((a, b) => a.time.compareTo(b.time));

    final readings = <SensorReading>[];

    for (final row in dhtRows) {
      final reading = _buildSensorReading(
        dhtRow: row,
        waterEntries: waterEntries,
        actuators: actuators,
      );

      if (reading != null) {
        readings.add(reading);
      }
    }

    readings.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return readings;
  }

  SensorReading? _buildSensorReading({
    required Map<String, dynamic> dhtRow,
    required List<_TimedRow> waterEntries,
    required ActuatorStates actuators,
  }) {
    final nodeId = dhtRow['node_id']?.toString().trim().toUpperCase();

    if (nodeId == null || !DhtSensorIds.contains(nodeId)) {
      return null;
    }

    final timestamp = _parseDate(dhtRow['recorded_at']);

    if (timestamp == null) {
      return null;
    }

    final temperature = _parseNumber(dhtRow['temperature']);
    final humidity = _parseNumber(dhtRow['humidity']);

    if (temperature == null || humidity == null) {
      return null;
    }

    // Sensor air bersifat greenhouse-wide dan tidak punya node_id.
    final waterRow = _waterRowAtOrBefore(waterEntries, timestamp);

    final tds = _parseNumber(waterRow?['tds_ppm']);
    final turbidity = _parseNumber(waterRow?['turbidity_ntu']);

    final dhtReading = DhtSensorReading(
      sensorId: nodeId,
      temperature: temperature,
      humidity: humidity,
      timestamp: timestamp,
      online: true,
    );

    return SensorReading(
      timestamp: timestamp,
      temperature: temperature,
      humidity: humidity,

      // pH dan water level belum ada di skema Supabase saat ini.
      ph: double.nan,
      waterLevel: double.nan,

      tds: tds ?? double.nan,
      turbidity: turbidity ?? double.nan,

      actuators: actuators,
      dhtSensors: [dhtReading],
      luxMeter: null,
    );
  }

  /// Mengembalikan baris air terakhir yang waktunya <= [target].
  /// [entries] harus sudah diurutkan naik berdasarkan waktu.
  Map<String, dynamic>? _waterRowAtOrBefore(
    List<_TimedRow> entries,
    DateTime target,
  ) {
    var low = 0;
    var high = entries.length - 1;
    var found = -1;

    while (low <= high) {
      final mid = (low + high) ~/ 2;

      if (entries[mid].time.isAfter(target)) {
        high = mid - 1;
      } else {
        found = mid;
        low = mid + 1;
      }
    }

    return found == -1 ? null : entries[found].row;
  }

  // ==========================================================
  // NODE ONLINE STATUS
  // ==========================================================

  bool _isNodeOnline(DateTime? lastSeen) {
    if (lastSeen == null) return false;

    final interval = AppSettings.normalizeSensorReadingInterval(
      settings.sensorReadingIntervalMinutes,
    );

    // Node dianggap offline jika tidak mengirim data
    // lebih dari dua kali interval pembacaan.
    final threshold = Duration(minutes: interval * 2);

    final difference = DateTime.now().difference(lastSeen);

    return !difference.isNegative && difference <= threshold;
  }

  // ==========================================================
  // ACTUATOR CONTROL
  // ==========================================================

  @override
  Future<void> setActuator(ActuatorId id, bool value) async {
    // Jangan menulis langsung ke tabel actuators dari Flutter.
    // Perintah aktuator akan dilewatkan ke Supabase Edge Function
    // yang aman pada tahap implementasi berikutnya.
    throw const GreenhouseApiException(
      'Kontrol aktuator belum diaktifkan. '
      'Backend perintah aktuator yang aman '
      'perlu disiapkan terlebih dahulu.',
    );
  }

  // ==========================================================
  // WEATHER (BMKG)
  // ==========================================================

  @override
  Future<WeatherData> loadWeather() async {
    final query = <String, String>{'adm4': '32.73.14.1002'};

    final headers = <String, String>{};

    final String endpoint;

    if (settings.bmkgApiKey.trim().isNotEmpty) {
      endpoint = 'https://use.apiindonesia.id/api/v1/cuaca';
      headers['x-api-key'] = settings.bmkgApiKey.trim();
    } else if (settings.normalizedApiBaseUrl.isNotEmpty) {
      endpoint = '${settings.normalizedApiBaseUrl}/api/weather';
    } else {
      endpoint = 'https://api.bmkg.go.id/publik/prakiraan-cuaca';
    }

    final uri = Uri.parse(endpoint).replace(queryParameters: query);

    try {
      final response = await _httpClient
          .get(uri, headers: headers.isEmpty ? null : headers)
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GreenhouseApiException(
          'Server cuaca mengembalikan status ${response.statusCode}.',
        );
      }

      final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));

      return _parseWeather(decoded);
    } on TimeoutException {
      throw const GreenhouseApiException(
        'Server cuaca tidak merespons. '
        'Coba periksa koneksi internet.',
      );
    } on SocketException {
      throw const GreenhouseApiException(
        'Tidak dapat terhubung ke server cuaca.',
      );
    } on http.ClientException {
      throw const GreenhouseApiException('Koneksi ke server cuaca terputus.');
    } on FormatException {
      throw const GreenhouseApiException(
        'Respons cuaca bukan JSON yang valid.',
      );
    }
  }

  // ==========================================================
  // WEATHER PARSER
  // ==========================================================

  WeatherData _parseWeather(dynamic decoded) {
    final candidates = <Map<String, dynamic>>[];

    _collectWeatherMaps(decoded, candidates);

    if (candidates.isEmpty) {
      throw const GreenhouseApiException(
        'Data suhu cuaca tidak ditemukan pada respons BMKG.',
      );
    }

    candidates.sort((a, b) {
      final timeA = _weatherTime(a);
      final timeB = _weatherTime(b);

      if (timeA == null && timeB == null) return 0;
      if (timeA == null) return -1;
      if (timeB == null) return 1;

      return timeA.compareTo(timeB);
    });

    // Pilih prakiraan terakhir yang sudah berlaku (waktunya <= sekarang).
    // Jika belum ada yang berlaku, pakai prakiraan paling awal.
    final now = DateTime.now();

    final data = candidates.lastWhere((candidate) {
      final time = _weatherTime(candidate);
      return time != null && !time.isAfter(now);
    }, orElse: () => candidates.first);

    final temperature = _firstNumber(data, [
      'temperature',
      'temperature_c',
      'temp',
      'suhu',
      't',
    ]);

    if (temperature == null) {
      throw const GreenhouseApiException('Data suhu cuaca tidak tersedia.');
    }

    final humidity = _firstNumber(data, [
      'humidity',
      'humidity_percent',
      'kelembapan',
      'hu',
      'rh',
    ]);

    final windSpeed = _firstNumber(data, [
      'wind_speed',
      'windSpeed',
      'kecepatan_angin',
      'ws',
    ]);

    final description =
        _firstString(data, [
          'description',
          'weather_desc',
          'weatherDesc',
          'desc',
          'cuaca',
          'weather',
          'condition',
        ]) ??
        'Cuaca tidak tersedia';

    final windDirection = _firstString(data, [
      'wind_direction',
      'windDirection',
      'arah_angin',
      'wd',
    ]);

    final location = _findWeatherLocation(decoded) ?? 'Bandung';

    final iconUrl = _firstString(data, [
      'icon',
      'icon_url',
      'iconUrl',
      'image',
    ]);

    return WeatherData(
      location: location,
      temperature: temperature,
      description: description,
      humidity: humidity,
      windSpeed: windSpeed,
      windDirection: windDirection,
      iconUrl: iconUrl,
      observedAt: _weatherTime(data),
      origin: DataOrigin.api,
    );
  }

  DateTime? _weatherTime(Map<String, dynamic> map) {
    return _parseDate(
      map['datetime'] ??
          map['local_datetime'] ??
          map['timestamp'] ??
          map['time'],
    );
  }

  void _collectWeatherMaps(
    dynamic value,
    List<Map<String, dynamic>> result, [
    int depth = 0,
  ]) {
    if (depth > 10) return;

    if (value is Map) {
      final map = _asMap(value);

      if (map == null) return;

      const markers = {
        'temperature',
        'temperature_c',
        'temp',
        'suhu',
        't',
        'weather_desc',
        'weatherDesc',
      };

      if (map.keys.any(markers.contains)) {
        result.add(map);
      }

      for (final item in map.values) {
        _collectWeatherMaps(item, result, depth + 1);
      }
    } else if (value is List) {
      for (final item in value) {
        _collectWeatherMaps(item, result, depth + 1);
      }
    }
  }

  String? _findWeatherLocation(dynamic value) {
    if (value is Map) {
      final map = _asMap(value) ?? {};

      final location = _asMap(map['location'] ?? map['lokasi']);

      if (location != null) {
        final village = _firstString(location, ['desa', 'village']);
        final city = _firstString(location, ['kotkab', 'city', 'kota']);

        if (village != null && city != null) {
          return '$village, $city';
        }

        if (village != null) return village;
        if (city != null) return city;
      }

      for (final item in map.values) {
        final found = _findWeatherLocation(item);

        if (found != null) return found;
      }
    } else if (value is List) {
      for (final item in value) {
        final found = _findWeatherLocation(item);

        if (found != null) return found;
      }
    }

    return null;
  }

  // ==========================================================
  // DATABASE ERROR MESSAGE
  // ==========================================================

  String _databaseError(PostgrestException error) {
    final message = error.message.toLowerCase();

    if (message.contains('permission denied') ||
        message.contains('row-level security') ||
        message.contains('rls')) {
      return 'Supabase menolak akses data. '
          'Periksa kebijakan SELECT pada tabel.';
    }

    if (message.contains('does not exist') ||
        message.contains('schema cache')) {
      return 'Tabel atau kolom Supabase tidak ditemukan. '
          'Periksa kembali struktur database.';
    }

    return 'Gagal mengambil data dari Supabase: ${error.message}';
  }

  // ==========================================================
  // JSON HELPERS
  // ==========================================================

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }

    return null;
  }

  List<Map<String, dynamic>> _asMapList(dynamic value) {
    if (value is! List) return [];

    final result = <Map<String, dynamic>>[];

    for (final item in value) {
      final map = _asMap(item);

      if (map != null) {
        result.add(map);
      }
    }

    return result;
  }

  // ==========================================================
  // NUMBER / STRING / DATE PARSERS
  // ==========================================================

  double? _parseNumber(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.').trim());
    }

    return null;
  }

  double? _firstNumber(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = _parseNumber(json[key]);

      if (value != null) return value;
    }

    return null;
  }

  String? _firstString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];

      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }

      if (value is num) {
        return value.toString();
      }
    }

    return null;
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) {
      return value.toLocal();
    }

    if (value is num) {
      final milliseconds = value > 100000000000
          ? value.toInt()
          : value.toInt() * 1000;

      return DateTime.fromMillisecondsSinceEpoch(
        milliseconds,
        isUtc: true,
      ).toLocal();
    }

    if (value is String) {
      return DateTime.tryParse(value)?.toLocal();
    }

    return null;
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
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

  return SupabaseRepository(settings: settings, httpClient: client);
}
