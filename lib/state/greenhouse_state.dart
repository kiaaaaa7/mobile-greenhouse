
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/format.dart';
import '../core/sensors.dart';
import '../data/demo_data.dart';
import '../data/greenhouse_repository.dart';
import '../data/models.dart';
import '../data/mqtt_service.dart';
import '../data/settings.dart';

// ============================================================
// ACTUATOR FAILURE
// ============================================================

class ActuatorFailure implements Exception {
  const ActuatorFailure(this.message);

  final String message;
}

// ============================================================
// GREENHOUSE STATE
// ============================================================

class GreenhouseState extends ChangeNotifier {
  GreenhouseState({
    required SettingsController settings,
    DemoDataSource? demoSource,
    http.Client? httpClient,
  })  : _settings = settings,
        _demoSource = demoSource ?? DemoDataSource() {
    _httpClient = httpClient;

    _repository = createRepository(
      settings.settings,
      demoSource: _demoSource,
      client: _httpClient,
    );

    _dataSettingsKey = _dataKey(settings.settings);
  }

  // ==========================================================
  // DEPENDENCIES
  // ==========================================================

  final SettingsController _settings;
  final DemoDataSource _demoSource;
  late final http.Client? _httpClient;

  late GreenhouseRepository _repository;
  late String _dataSettingsKey;
  MqttGreenhouseService? _mqtt;
  String? _mqttAlert;

  // ==========================================================
  // TIMERS AND CACHE
  // ==========================================================

  final Map<StatsRange, StatsBundle> _statsCache = {};

  final List<Timer> _timers = [];

  // ==========================================================
  // GREENHOUSE SNAPSHOT
  // ==========================================================

  GreenhouseSnapshot? _snapshot;

  ActuatorStates _actuators = const ActuatorStates();

  bool _actuatorsInitialized = false;

  // ==========================================================
  // APPLICATION STATE
  // ==========================================================

  bool _initialLoading = true;
  bool _refreshing = false;
  bool _manualRefreshing = false;

  bool _appActive = true;
  bool _disposed = false;

  int _loadGeneration = 0;

  // ==========================================================
  // ERROR STATE
  // ==========================================================

  String? _error;

  bool _errorDismissed = false;

  DateTime? _staleDismissedFor;

  // ==========================================================
  // STATISTICS STATE
  // ==========================================================

  StatsRange _statsRange = StatsRange.today;

  List<SensorReading> _statsReadings = const [];

  Map<ActuatorId, int>? _statsUsage;

  bool _statsLoading = false;

  String? _statsError;

  int _statsRequest = 0;

  bool _statsEverLoaded = false;

  // ==========================================================
  // WEATHER STATE
  // ==========================================================

  WeatherData? _weather;

  bool _weatherLoading = false;

  String? _weatherError;

  DateTime? _weatherLoadedAt;

  int _weatherRequest = 0;

  // ==========================================================
  // SNAPSHOT GETTERS
  // ==========================================================

  GreenhouseSnapshot? get snapshot => _snapshot;

  SensorReading? get latest => _snapshot?.latest;

  NodeInfo? get node => _snapshot?.node;

  List<SensorReading> get readings =>
      _snapshot?.history ?? const [];

  // ==========================================================
  // DATA SOURCE GETTERS
  // ==========================================================

  DataOrigin get origin =>
      _snapshot?.origin ??
          (_settings.settings.isDemo
              ? DataOrigin.demo
              : DataOrigin.api);

  bool get isDemo => _settings.settings.isDemo;

  bool get isMqtt => _settings.settings.isMqtt;

  String? get mqttAlert => _mqttAlert;

  String get sourceLabel {
    if (isDemo) return 'Data demo';
    if (isMqtt) return 'MQTT Live';
    return 'REST API';
  }

  String get sourceDetail {
    if (isDemo) return 'Simulasi lokal';

    final base =
        _settings.settings.normalizedApiBaseUrl;

    final uri = Uri.tryParse(base);

    return uri?.host.isNotEmpty == true
        ? uri!.host
        : base;
  }

  // ==========================================================
  // ACTUATOR GETTERS
  // ==========================================================

  ActuatorStates get actuators => _actuators;

  // ==========================================================
  // APPLICATION LOADING GETTERS
  // ==========================================================

  bool get initialLoading => _initialLoading;

  bool get isRefreshing => _refreshing;

  bool get isManualRefreshing => _manualRefreshing;

  String? get error => _error;

  bool get errorDismissed => _errorDismissed;

  // ==========================================================
  // STATISTICS GETTERS
  // ==========================================================

  StatsRange get statsRange => _statsRange;

  List<SensorReading> get statsReadings => _statsReadings;

  Map<ActuatorId, int>? get statsUsage => _statsUsage;

  bool get statsLoading => _statsLoading;

  String? get statsError => _statsError;

  bool get statsHasData => _statsReadings.isNotEmpty;

  bool get statsEverLoaded => _statsEverLoaded;

  DataOrigin get statsOrigin =>
      _statsCache[_statsRange]?.origin ?? origin;

  // ==========================================================
  // WEATHER GETTERS
  // ==========================================================

  WeatherData? get weather => _weather;

  bool get weatherLoading => _weatherLoading;

  String? get weatherError => _weatherError;

  // ==========================================================
  // SENSOR READING INTERVAL
  // ==========================================================

  int get sensorReadingIntervalMinutes =>
      AppSettings.normalizeSensorReadingInterval(
        _settings.settings.sensorReadingIntervalMinutes,
      );

  String get sensorReadingIntervalLabel =>
      '$sensorReadingIntervalMinutes menit';

  Duration get automaticRefreshInterval =>
      Duration(
        minutes: sensorReadingIntervalMinutes,
      );

  // ==========================================================
  // SENSOR STATUS
  // ==========================================================

  bool get isStale {
    final reading = latest;

    if (reading == null) return false;

    return DateTime.now().difference(reading.timestamp) >
        const Duration(minutes: 15);
  }

  bool get showStaleBanner {
    final reading = latest;

    if (reading == null || !isStale) {
      return false;
    }

    return _staleDismissedFor != reading.timestamp;
  }

  bool get showErrorBanner =>
      _error != null &&
          !_errorDismissed &&
          _snapshot != null;

  bool get nodeOnline => node?.online ?? false;

  List<SensorSpec> get warningSensors {
    final reading = latest;

    if (reading == null) {
      return const [];
    }

    return Sensors.all
        .where(
          (spec) =>
      spec.statusFor(
        reading.valueOf(spec.kind),
      ) ==
          SensorStatus.warning,
    )
        .toList(growable: false);
  }

  bool get waterCritical {
    final reading = latest;

    return reading != null &&
        WaterLevel.isCritical(reading.waterLevel);
  }

  // ==========================================================
  // GREENHOUSE HEALTH STATUS
  // ==========================================================

  bool get isHealthy {
    return latest != null &&
        nodeOnline &&
        !isStale &&
        warningSensors.isEmpty &&
        !waterCritical;
  }

  String get statusLabel {
    if (latest == null) return 'Menunggu data';

    if (isStale) return 'Data basi';

    if (!nodeOnline) return 'Node offline';

    if (isHealthy) return 'Aman';

    return 'Waspada';
  }

  String get statusMessage {
    if (latest == null) {
      return 'Belum ada pembacaan sensor yang diterima.';
    }

    if (isStale) {
      return 'Pembacaan terakhir '
          '${_relative(latest!.timestamp)}. '
          'Periksa node atau koneksi.';
    }

    if (!nodeOnline) {
      return 'Node ${node?.id ?? 'ESP'} sedang tidak terhubung.';
    }

    final issues = warningSensors.length;

    if (issues == 0 && !waterCritical) {
      return 'Semua ${Sensors.all.length} sensor '
          'berada dalam ambang normal.';
    }

    final parts = <String>[];

    if (issues > 0) {
      parts.add('$issues sensor di luar ambang');
    }

    if (waterCritical) {
      parts.add('level air di bawah 40%');
    }

    return '${parts.join(' dan ')}.';
  }

  // ==========================================================
  // TEMPERATURE STATISTICS
  // ==========================================================

  double? get averageTemperatureValue {
    if (readings.isEmpty) return null;

    final total = readings.fold<double>(
      0,
          (sum, reading) => sum + reading.temperature,
    );

    return total / readings.length;
  }

  String? get averageTemperature {
    final value = averageTemperatureValue;

    return value == null
        ? null
        : Fmt.number(value, 1);
  }

  // ==========================================================
  // SELECTED NODE AND DEMO SCENARIO
  // ==========================================================

  DemoScenario get demoScenario =>
      _settings.settings.demoScenario;

  String get selectedNodeId =>
      _settings.settings.selectedNodeId;

  // ==========================================================
  // SWITCH NODE
  // ==========================================================

  Future<void> switchNode(String nodeId) async {
    final next = _settings.settings.copyWith(
      selectedNodeId: nodeId,
    );

    await _settings.save(next);
  }

  // ==========================================================
  // INITIALIZE
  // ==========================================================

  Future<void> init() async {
    if (_disposed) return;

    _settings.addListener(_onSettingsChanged);

    _startPolling();

    if (isMqtt) {
      await _connectMqtt();
      return;
    }

    await refresh();
  }

  // ==========================================================
  // REFRESH GREENHOUSE DATA
  // ==========================================================

  Future<void> _connectMqtt() async {
    if (_disposed) return;

    final s = _settings.settings;
    _mqtt ??= MqttGreenhouseService(onUpdate: _handleMqttUpdate);

    _initialLoading = _snapshot == null;
    _refreshing = true;
    _error = null;
    _errorDismissed = false;
    _safeNotify();

    await _mqtt!.connect(
      MqttConfig(
        host: s.mqttHost,
        port: s.mqttPort,
        path: s.mqttPath,
        clientId: s.mqttClientId,
        username: s.mqttUsername,
        password: s.mqttPassword,
        useSsl: s.mqttUseSsl,
      ),
    );

    if (!_disposed) {
      _initialLoading = false;
      _refreshing = false;
      _manualRefreshing = false;
      _safeNotify();
    }
  }

  void _handleMqttUpdate(MqttUpdate update) {
    if (_disposed || !isMqtt) return;

    _snapshot = update.snapshot;
    _mqttAlert = update.alertMessage;
    _error = update.error;
    if (update.error == null) {
      _errorDismissed = false;
    }

    final latest = update.snapshot.latest;
    if (latest != null) {
      _actuators = latest.actuators;
      _actuatorsInitialized = true;
    }

    _statsReadings = update.snapshot.history;
    _initialLoading = false;
    _refreshing = false;
    _manualRefreshing = false;
    _safeNotify();
  }

  Future<void> refresh({
    bool manual = false,
  }) async {
    if (_refreshing || _disposed) return;

    if (isMqtt) {
      unawaited(_loadWeather(force: manual));
      if (manual || _mqtt?.isConnected != true) {
        _manualRefreshing = manual;
        await _connectMqtt();
      }
      return;
    }

    final generation = _loadGeneration;

    _refreshing = true;

    unawaited(
      _loadWeather(force: manual),
    );

    _manualRefreshing = manual;

    if (manual) {
      _errorDismissed = false;
    }

    if (!_initialLoading) {
      _safeNotify();
    }

    try {
      final snapshot = await _repository.loadSnapshot();

      if (_disposed || generation != _loadGeneration) {
        return;
      }

      _snapshot = snapshot;

      _error = null;

      _errorDismissed = false;

      final latest = snapshot.latest;

      if (latest != null &&
          (!_actuatorsInitialized || !isDemo)) {
        _actuators = latest.actuators;

        _actuatorsInitialized = true;
      }
    } catch (error) {
      if (_disposed || generation != _loadGeneration) {
        return;
      }

      final message = _messageFor(error);

      if (_error != message) {
        _errorDismissed = false;
      }

      _error = message;
    } finally {
      if (!_disposed &&
          generation == _loadGeneration) {
        _initialLoading = false;

        _refreshing = false;

        _manualRefreshing = false;

        _safeNotify();
      }
    }
  }

  // ==========================================================
  // WEATHER REFRESH
  // ==========================================================

  Future<void> refreshWeather() =>
      _loadWeather(force: true);

  // ==========================================================
  // LOAD WEATHER
  // ==========================================================

  Future<void> _loadWeather({
    bool force = false,
  }) async {
    if (_disposed || _weatherLoading) return;

    final loadedAt = _weatherLoadedAt;

    if (!force &&
        loadedAt != null &&
        DateTime.now().difference(loadedAt) <
            const Duration(minutes: 10)) {
      return;
    }

    final request = ++_weatherRequest;

    _weatherLoading = true;

    _weatherError = null;

    _safeNotify();

    try {
      final weather = await _fetchWeather();

      if (_disposed || request != _weatherRequest) {
        return;
      }

      _weather = weather;

      _weatherLoadedAt = DateTime.now();
    } catch (error) {
      if (_disposed || request != _weatherRequest) {
        return;
      }

      _weatherError = _weatherMessageFor(error);

      if (_settings.settings.isDemo) {
        final weather = await _demoSource.loadWeather(
          _settings.settings,
        );

        if (_disposed || request != _weatherRequest) {
          return;
        }

        _weather = weather;

        _weatherLoadedAt = DateTime.now();
      }
    } finally {
      if (!_disposed && request == _weatherRequest) {
        _weatherLoading = false;

        _safeNotify();
      }
    }
  }

  // ==========================================================
  // FETCH WEATHER
  // ==========================================================

  Future<WeatherData> _fetchWeather() async {
    final settings = _settings.settings;

    final client = ApiClient(
      baseUrl: settings.isDemo
          ? ''
          : settings.normalizedApiBaseUrl,
      bmkgApiKey: settings.bmkgApiKey,
      client: _httpClient,
    );

    try {
      return await client.fetchWeather();
    } finally {
      if (_httpClient == null) {
        client.close();
      }
    }
  }

  // ==========================================================
  // REFRESH STATISTICS
  // ==========================================================

  Future<void> refreshStatistics({
    bool force = false,
  }) async {
    if (_disposed) return;

    final request = ++_statsRequest;

    final range = _statsRange;

    final cached = _statsCache[range];

    if (cached != null) {
      _statsReadings = cached.readings;

      _statsUsage = cached.usageMinutes;

      _statsError = null;

      _safeNotify();

      if (!force &&
          DateTime.now().difference(cached.loadedAt) <
              const Duration(seconds: 45)) {
        return;
      }
    }

    _statsLoading = true;

    _statsError = null;

    _safeNotify();

    try {
      final bundle =
      await _repository.loadStatistics(range);

      if (_disposed ||
          request != _statsRequest ||
          range != _statsRange) {
        return;
      }

      _statsCache[range] = bundle;

      _statsReadings = bundle.readings;

      _statsUsage = bundle.usageMinutes;

      _statsError = null;

      _statsEverLoaded = true;
    } catch (error) {
      if (_disposed ||
          request != _statsRequest ||
          range != _statsRange) {
        return;
      }

      _statsError = _messageFor(error);
    } finally {
      if (!_disposed &&
          request == _statsRequest &&
          range == _statsRange) {
        _statsLoading = false;

        _safeNotify();
      }
    }
  }

  // ==========================================================
  // SELECT STATISTICS RANGE
  // ==========================================================

  void selectStatsRange(StatsRange range) {
    if (_statsRange == range) return;

    _statsRange = range;

    _statsError = null;

    final cached = _statsCache[range];

    if (cached != null) {
      _statsReadings = cached.readings;

      _statsUsage = cached.usageMinutes;
    } else {
      _statsReadings = const [];

      _statsUsage = null;
    }

    _safeNotify();

    unawaited(refreshStatistics());
  }

  // ==========================================================
  // SET ACTUATOR
  // ==========================================================

  Future<void> setActuator(
      ActuatorId id,
      bool value,
      ) async {
    final previous = _actuators;

    _actuators = _actuators.withValue(
      id,
      value,
    );

    _actuatorsInitialized = true;

    _safeNotify();

    try {
      if (isMqtt) {
        final ok = await _mqtt?.publishActuator(id, value) ?? false;
        if (!ok) {
          throw const ActuatorFailure(
            'MQTT belum terhubung. Coba muat ulang koneksi.',
          );
        }
      } else {
        await _repository.setActuator(id, value);
      }
    } catch (error) {
      if (_disposed) return;

      _actuators = _actuators.withValue(
        id,
        previous.valueOf(id),
      );

      _safeNotify();

      throw ActuatorFailure(
        _messageFor(error),
      );
    }
  }

  // ==========================================================
  // DISMISS STALE BANNER
  // ==========================================================

  void dismissStaleBanner() {
    final reading = latest;

    if (reading == null) return;

    _staleDismissedFor = reading.timestamp;

    _safeNotify();
  }

  // ==========================================================
  // DISMISS ERROR
  // ==========================================================

  void dismissError() {
    _errorDismissed = true;

    _safeNotify();
  }

  // ==========================================================
  // APPLICATION LIFECYCLE
  // ==========================================================

  void setAppActive(bool active) {
    if (_appActive == active || _disposed) return;

    _appActive = active;

    if (active) {
      _startPolling();

      unawaited(refresh());

      if (_statsEverLoaded) {
        unawaited(
          refreshStatistics(force: true),
        );
      }
    } else {
      _stopPolling();
    }
  }

  // ==========================================================
  // AUTOMATIC POLLING
  // ==========================================================

  void _startPolling() {
    // Cancel existing timers first.
    _stopPolling();

    // Do not run polling when application is inactive.
    if (!_appActive || _disposed) return;

    // Read the selected interval from AppSettings.
    //
    // Supported values:
    // 5  minutes
    // 15 minutes
    // 30 minutes
    // 60 minutes
    //
    // This controls automatic refresh requests made by
    // the mobile application to its data source.
    //
    // It does not change the ESP32 firmware sampling interval.

    final interval = automaticRefreshInterval;

    _timers.add(
      Timer.periodic(interval, (_) {
        if (_appActive && !_disposed) {
          unawaited(refresh());
        }
      }),
    );
  }

  // ==========================================================
  // STOP POLLING
  // ==========================================================

  void _stopPolling() {
    for (final timer in _timers) {
      timer.cancel();
    }

    _timers.clear();
  }

  // ==========================================================
  // SETTINGS LISTENER
  // ==========================================================

  void _onSettingsChanged() {
    if (_disposed) return;

    final settings = _settings.settings;

    final dataKey = _dataKey(settings);

    // --------------------------------------------------------
    // INTERVAL-ONLY OR OTHER NON-DATA SETTINGS CHANGE
    // --------------------------------------------------------
    //
    // If data source, scenario, node, API URL, and BMKG key
    // have not changed, the repository does not need to
    // be recreated.
    //
    // Restart polling so the selected interval is applied.
    // Existing snapshot and statistics cache are preserved.

    if (dataKey == _dataSettingsKey) {
      _startPolling();

      _safeNotify();

      return;
    }

    // --------------------------------------------------------
    // DATA SOURCE OR NODE CHANGE
    // --------------------------------------------------------

    _dataSettingsKey = dataKey;

    if (!settings.isMqtt) {
      unawaited(_mqtt?.disconnect());
      _mqttAlert = null;
    }

    _repository.dispose();

    _repository = createRepository(
      settings,
      demoSource: _demoSource,
      client: _httpClient,
    );

    _loadGeneration++;

    _initialLoading = true;

    _refreshing = false;

    _manualRefreshing = false;

    _snapshot = null;

    _actuators = const ActuatorStates();

    _actuatorsInitialized = false;

    // Reset statistics.
    _statsRequest++;

    _statsCache.clear();

    _statsReadings = const [];

    _statsUsage = null;

    _statsError = null;

    _statsLoading = false;

    _statsEverLoaded = false;

    _staleDismissedFor = null;

    // Reset weather state.
    _weatherRequest++;

    _weather = null;

    _weatherError = null;

    _weatherLoading = false;

    _weatherLoadedAt = null;

    // Reset error state.
    _error = null;

    _errorDismissed = false;

    // Restart automatic polling.
    _startPolling();

    _safeNotify();

    // Load new data.
    if (settings.isMqtt) {
      unawaited(_connectMqtt());
    } else {
      unawaited(refresh());
    }

    unawaited(
      refreshStatistics(force: true),
    );

    unawaited(
      _loadWeather(force: true),
    );
  }

  // ==========================================================
  // DATA SETTINGS KEY
  // ==========================================================

  String _dataKey(AppSettings settings) {
    return '${settings.mode.name}|'
        '${settings.demoScenario.name}|'
        '${settings.normalizedApiBaseUrl}|'
        '${settings.mqttHost}:${settings.mqttPort}${settings.mqttPath}|'
        '${settings.mqttClientId}|${settings.mqttUseSsl}|'
        '${settings.selectedNodeId}|'
        '${settings.bmkgApiKey}';
  }

  // ==========================================================
  // ERROR MESSAGE
  // ==========================================================

  String _messageFor(Object error) {
    if (error is GreenhouseApiException) {
      return error.message;
    }

    if (error is ActuatorFailure) {
      return error.message;
    }

    return 'Terjadi kesalahan saat memuat data. Coba lagi.';
  }

  // ==========================================================
  // WEATHER ERROR MESSAGE
  // ==========================================================

  String _weatherMessageFor(Object error) {
    if (error is GreenhouseApiException) {
      return error.message;
    }

    return 'Cuaca BMKG tidak dapat dimuat. '
        'Periksa koneksi ke server.';
  }

  // ==========================================================
  // RELATIVE TIME FORMAT
  // ==========================================================

  String _relative(DateTime timestamp) {
    final difference =
    DateTime.now().difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'kurang dari semenit lalu';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} menit lalu';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    }

    return '${difference.inDays} hari lalu';
  }

  // ==========================================================
  // SAFE NOTIFY
  // ==========================================================

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _disposed = true;

    _stopPolling();

    _settings.removeListener(_onSettingsChanged);

    _repository.dispose();

    unawaited(_mqtt?.dispose());

    super.dispose();
  }
}
