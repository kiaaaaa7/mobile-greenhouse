
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
// DATA SOURCE MODE
// ============================================================

enum DataSourceMode {
  demo,
  mqtt,
  api,
}

// ============================================================
// DEMO SCENARIO
// ============================================================

enum DemoScenario {
  healthy('Normal'),
  warning('Perlu perhatian'),
  stale('Data basi');

  const DemoScenario(this.label);

  final String label;
}

// ============================================================
// APP SETTINGS
// ============================================================

class AppSettings {
  const AppSettings({
    this.mode = DataSourceMode.api,
    this.demoScenario = DemoScenario.healthy,
    this.apiBaseUrl = '',
    this.mqttHost = 'broker.hivemq.com',
    this.mqttPort = 8884,
    this.mqttPath = '/mqtt',
    this.mqttClientId = 'ghmonitor-test-001',
    this.mqttUsername = '',
    this.mqttPassword = '',
    this.mqttUseSsl = true,
    this.selectedNodeId = 'ESP_01',
    this.bmkgApiKey = '',
    this.sensorReadingIntervalMinutes = 1,
  });

  // ----------------------------------------------------------
  // SUPPORTED SENSOR READING INTERVALS
  // ----------------------------------------------------------

  static const List<int> supportedSensorReadingIntervals = [1];

  // ----------------------------------------------------------
  // SETTINGS PROPERTIES
  // ----------------------------------------------------------

  final DataSourceMode mode;
  final DemoScenario demoScenario;

  final String apiBaseUrl;
  final String mqttHost;
  final int mqttPort;
  final String mqttPath;
  final String mqttClientId;
  final String mqttUsername;
  final String mqttPassword;
  final bool mqttUseSsl;
  final String selectedNodeId;
  final String bmkgApiKey;

  // Interval refresh data otomatis pada aplikasi, dalam menit.
  // Nilainya ditetapkan satu menit; sampling ESP32 diatur terpisah.
  final int sensorReadingIntervalMinutes;

  // ----------------------------------------------------------
  // DEFAULT SETTINGS
  // ----------------------------------------------------------

  static const AppSettings defaults = AppSettings();

  // ----------------------------------------------------------
  // NORMALIZED URL
  // ----------------------------------------------------------

  String get normalizedApiBaseUrl =>
      apiBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');

  // ----------------------------------------------------------
  // DATA SOURCE STATUS
  // ----------------------------------------------------------

  bool get isDemo => mode == DataSourceMode.demo;

  bool get isMqtt => mode == DataSourceMode.mqtt;

  // ----------------------------------------------------------
  // INTERVAL LABEL
  // ----------------------------------------------------------

  String get sensorReadingIntervalLabel =>
      '$sensorReadingIntervalMinutes menit';

  // ----------------------------------------------------------
  // NORMALIZE SENSOR READING INTERVAL
  // ----------------------------------------------------------

  static int normalizeSensorReadingInterval(dynamic value) {
    final int? parsed = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '');

    if (parsed != null &&
        supportedSensorReadingIntervals.contains(parsed)) {
      return parsed;
    }

    return 1;
  }

  // ----------------------------------------------------------
  // COPY WITH
  // ----------------------------------------------------------

  AppSettings copyWith({
    DataSourceMode? mode,
    DemoScenario? demoScenario,
    String? apiBaseUrl,
    String? mqttHost,
    int? mqttPort,
    String? mqttPath,
    String? mqttClientId,
    String? mqttUsername,
    String? mqttPassword,
    bool? mqttUseSsl,
    String? selectedNodeId,
    String? bmkgApiKey,
    int? sensorReadingIntervalMinutes,
  }) {
    return AppSettings(
      mode: mode ?? this.mode,
      demoScenario: demoScenario ?? this.demoScenario,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      mqttHost: mqttHost ?? this.mqttHost,
      mqttPort: mqttPort ?? this.mqttPort,
      mqttPath: mqttPath ?? this.mqttPath,
      mqttClientId: mqttClientId ?? this.mqttClientId,
      mqttUsername: mqttUsername ?? this.mqttUsername,
      mqttPassword: mqttPassword ?? this.mqttPassword,
      mqttUseSsl: mqttUseSsl ?? this.mqttUseSsl,
      selectedNodeId: selectedNodeId ?? this.selectedNodeId,
      bmkgApiKey: bmkgApiKey ?? this.bmkgApiKey,
      sensorReadingIntervalMinutes:
          sensorReadingIntervalMinutes ?? this.sensorReadingIntervalMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'demoScenario': demoScenario.name,
        'apiBaseUrl': apiBaseUrl,
        'mqttHost': mqttHost,
        'mqttPort': mqttPort,
        'mqttPath': mqttPath,
        'mqttClientId': mqttClientId,
        'mqttUsername': mqttUsername,
        'mqttPassword': mqttPassword,
        'mqttUseSsl': mqttUseSsl,
        'selectedNodeId': selectedNodeId,
        'bmkgApiKey': bmkgApiKey,
        'sensorReadingIntervalMinutes': sensorReadingIntervalMinutes,
      };

  static AppSettings fromJson(Map<String, dynamic> json) {
    return AppSettings(
      mode: DataSourceMode.values.firstWhere(
        (value) => value.name == json['mode'],
        orElse: () => DataSourceMode.api,
      ),
      demoScenario: DemoScenario.values.firstWhere(
        (value) => value.name == json['demoScenario'],
        orElse: () => DemoScenario.healthy,
      ),
      apiBaseUrl: json['apiBaseUrl'] as String? ?? '',
      mqttHost: json['mqttHost'] as String? ?? 'broker.hivemq.com',
      mqttPort: (json['mqttPort'] as num?)?.toInt() ?? 8884,
      mqttPath: json['mqttPath'] as String? ?? '/mqtt',
      mqttClientId: json['mqttClientId'] as String? ?? 'ghmonitor-test-001',
      mqttUsername: json['mqttUsername'] as String? ?? '',
      mqttPassword: json['mqttPassword'] as String? ?? '',
      mqttUseSsl: json['mqttUseSsl'] as bool? ?? true,
      selectedNodeId: json['selectedNodeId'] as String? ?? 'ESP_01',
      bmkgApiKey: json['bmkgApiKey'] as String? ?? '',
      sensorReadingIntervalMinutes: normalizeSensorReadingInterval(
        json['sensorReadingIntervalMinutes'],
      ),
    );
  }
}

// ============================================================
// URL VALIDATION RULES
// ============================================================

abstract final class UrlRules {
  static const _httpSchemes = {
    'http',
    'https',
  };

  // ----------------------------------------------------------
  // NORMALIZE BASE URL
  // ----------------------------------------------------------

  static String normalizeBase(String value) {
    final trimmed = value
        .trim()
        .replaceFirst(RegExp(r'/+$'), '');

    if (trimmed.isEmpty) return '';

    if (!trimmed.contains('://')) {
      return 'http://$trimmed';
    }

    return trimmed;
  }

  // ----------------------------------------------------------
  // VALIDATE API URL
  // ----------------------------------------------------------

  static String? validateBase(String value) {
    if (value.trim().isEmpty) {
      return 'Base URL API wajib diisi untuk mode REST.';
    }

    return _validate(
      value,
      _httpSchemes,
      'Gunakan http:// atau https://.',
    );
  }

  // ----------------------------------------------------------
  // GENERIC URL VALIDATOR
  // ----------------------------------------------------------

  static String? _validate(
      String value,
      Set<String> schemes,
      String message,
      ) {
    final uri = Uri.tryParse(value.trim());

    if (uri == null ||
        !schemes.contains(uri.scheme) ||
        uri.host.isEmpty) {
      return message;
    }

    return null;
  }
}

// ============================================================
// SETTINGS STORE
// ============================================================

class SettingsStore {
  static const _key = 'i_will_greenhouse_settings_v1';

  // ----------------------------------------------------------
  // LOAD SETTINGS
  // ----------------------------------------------------------

  Future<AppSettings> load() async {
    try {
      final preferences =
      await SharedPreferences.getInstance();

      final raw = preferences.getString(_key);

      if (raw == null || raw.isEmpty) {
        return AppSettings.defaults;
      }

      final decoded = jsonDecode(raw);

      if (decoded is! Map<String, dynamic>) {
        return AppSettings.defaults;
      }

      return AppSettings.fromJson(decoded);
    } catch (_) {
      return AppSettings.defaults;
    }
  }

  // ----------------------------------------------------------
  // SAVE SETTINGS
  // ----------------------------------------------------------

  Future<void> save(AppSettings settings) async {
    final preferences =
    await SharedPreferences.getInstance();

    final written = await preferences.setString(
      _key,
      jsonEncode(settings.toJson()),
    );

    if (!written) {
      throw StateError(
        'Pengaturan tidak dapat disimpan di perangkat.',
      );
    }
  }
}

// ============================================================
// SETTINGS CONTROLLER
// ============================================================

class SettingsController extends ChangeNotifier {
  SettingsController({
    required AppSettings initial,
    SettingsStore? store,
  })  : _settings = initial,
        _store = store ?? SettingsStore();

  final SettingsStore _store;

  AppSettings _settings;

  AppSettings get settings => _settings;

  // ----------------------------------------------------------
  // SAVE AND NOTIFY
  // ----------------------------------------------------------

  Future<void> save(AppSettings next) async {
    await _store.save(next);

    if (identical(next, _settings)) return;

    _settings = next;

    notifyListeners();
  }
}
