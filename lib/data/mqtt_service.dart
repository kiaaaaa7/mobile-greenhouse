import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import 'models.dart';

abstract final class MqttTopics {
  static const suhu = 'ghmonitor/sensor/suhu';
  static const ketinggianAir = 'ghmonitor/sensor/ketinggian_air';
  static const turbidity = 'ghmonitor/sensor/turbidity';
  static const tds = 'ghmonitor/sensor/tds';
  static const intensitasCahaya = 'ghmonitor/sensor/intensitas_cahaya';
  static const ph = 'ghmonitor/sensor/ph';
  static const kelembapan = 'ghmonitor/sensor/kelembapan';
  static const systemStatus = 'ghmonitor/system/status';
  static const systemAlert = 'ghmonitor/system/alert';
  static const pompaAir = 'ghmonitor/actuator/pompa_air';

  static const List<String> all = [
    suhu,
    kelembapan,
    ketinggianAir,
    turbidity,
    tds,
    intensitasCahaya,
    ph,
    systemStatus,
    systemAlert,
    pompaAir,
  ];
}

class MqttConfig {
  const MqttConfig({
    this.host = 'broker.hivemq.com',
    this.port = 8884,
    this.path = '/mqtt',
    this.clientId = 'ghmonitor-test-001',
    this.username = '',
    this.password = '',
    this.keepAliveSeconds = 60,
    this.useSsl = true,
  });

  final String host;
  final int port;
  final String path;
  final String clientId;
  final String username;
  final String password;
  final int keepAliveSeconds;
  final bool useSsl;

  String get normalizedPath {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return '/mqtt';
    return trimmed.startsWith('/') ? trimmed : '/$trimmed';
  }

  String get wsUrl {
    final scheme = useSsl ? 'wss' : 'ws';
    final cleanHost = host.trim().replaceFirst(RegExp(r'^wss?://'), '');
    return '$scheme://$cleanHost$normalizedPath';
  }
}

class MqttUpdate {
  const MqttUpdate({
    required this.connected,
    required this.snapshot,
    this.systemStatus,
    this.alertMessage,
    this.error,
  });

  final bool connected;
  final GreenhouseSnapshot snapshot;
  final String? systemStatus;
  final String? alertMessage;
  final String? error;
}

class MqttGreenhouseService {
  MqttGreenhouseService({
    required this.onUpdate,
  });

  final ValueChanged<MqttUpdate> onUpdate;

  MqttServerClient? _client;
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _subscription;

  bool _connected = false;
  bool _disposed = false;
  String? _systemStatus;
  String? _lastAlert;

  // Rolling sensor values updated as individual MQTT topics arrive.
  double _temperature = 0;
  double _humidity = 0;
  double _ph = 0;
  double _tds = 0;
  double _turbidity = 0;
  double _waterLevel = 0;
  double? _lux;
  bool _hasAnySensorMessage = false;
  ActuatorStates _actuators = const ActuatorStates();
  final List<SensorReading> _history = [];

  bool get isConnected => _connected;

  Future<void> connect(MqttConfig config) async {
    await disconnect();
    if (_disposed) return;

    // Append a short suffix so mobile and web clients do not kick each other
    // off the broker when both share the same base Client ID.
    final suffix = Random().nextInt(0xFFFF).toRadixString(16).padLeft(4, '0');
    final baseId = config.clientId.trim().isEmpty
        ? 'ghmonitor-test-001'
        : config.clientId.trim();
    final effectiveClientId = '$baseId-$suffix';

    final client = MqttServerClient.withPort(
      config.wsUrl,
      effectiveClientId,
      config.port,
    );

    client.useWebSocket = true;
    client.websocketProtocols = MqttClientConstants.protocolsSingleDefault;
    client.keepAlivePeriod = config.keepAliveSeconds;
    client.autoReconnect = true;
    client.resubscribeOnAutoReconnect = true;
    client.logging(on: false);

    client.onConnected = () {
      if (_disposed) return;
      _connected = true;
      _subscribeAll(client);
      _emit();
    };

    client.onDisconnected = () {
      if (_disposed) return;
      _connected = false;
      _emit();
    };

    client.onAutoReconnected = () {
      if (_disposed) return;
      _connected = true;
      _subscribeAll(client);
      _emit();
    };

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(effectiveClientId)
        .startClean()
        .withWillQos(MqttQos.atMostOnce);
    client.connectionMessage = connMessage;

    _client = client;

    try {
      final user = config.username.trim();
      final pass = config.password.trim();
      if (user.isNotEmpty) {
        await client.connect(user, pass.isEmpty ? null : pass);
      } else {
        await client.connect();
      }
    } catch (e) {
      _connected = false;
      _emit(error: 'Gagal terhubung ke MQTT (${config.host}:${config.port}): $e');
      return;
    }

    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      _connected = false;
      _emit(
        error: 'Koneksi MQTT ditolak '
            '(${client.connectionStatus?.returnCode ?? 'unknown'}).',
      );
      return;
    }

    _connected = true;
    _subscribeAll(client);

    _subscription?.cancel();
    _subscription = client.updates?.listen(_handleMessages);
    _emit();
  }

  void _subscribeAll(MqttServerClient client) {
    for (final topic in MqttTopics.all) {
      client.subscribe(topic, MqttQos.atMostOnce);
    }
  }

  void _handleMessages(List<MqttReceivedMessage<MqttMessage>> events) {
    if (_disposed || events.isEmpty) return;

    var sensorChanged = false;
    final now = DateTime.now();

    for (final event in events) {
      final payload = event.payload;
      if (payload is! MqttPublishMessage) continue;

      final raw = MqttPublishPayload.bytesToStringAsString(
        payload.payload.message,
      ).trim();

      switch (event.topic) {
        case MqttTopics.suhu:
          final v = _parseDouble(raw);
          if (v != null) {
            _temperature = v;
            _hasAnySensorMessage = true;
            sensorChanged = true;
          }
          break;
        case MqttTopics.kelembapan:
          final v = _parseDouble(raw);
          if (v != null) {
            _humidity = v;
            _hasAnySensorMessage = true;
            sensorChanged = true;
          }
          break;
        case MqttTopics.ketinggianAir:
          final v = _parseDouble(raw);
          if (v != null) {
            _waterLevel = v;
            _hasAnySensorMessage = true;
            sensorChanged = true;
          }
          break;
        case MqttTopics.turbidity:
          final v = _parseDouble(raw);
          if (v != null) {
            _turbidity = v;
            _hasAnySensorMessage = true;
            sensorChanged = true;
          }
          break;
        case MqttTopics.tds:
          final v = _parseDouble(raw);
          if (v != null) {
            _tds = v;
            _hasAnySensorMessage = true;
            sensorChanged = true;
          }
          break;
        case MqttTopics.intensitasCahaya:
          final v = _parseDouble(raw);
          if (v != null) {
            _lux = v;
            _hasAnySensorMessage = true;
            sensorChanged = true;
          }
          break;
        case MqttTopics.ph:
          final v = _parseDouble(raw);
          if (v != null) {
            _ph = v;
            _hasAnySensorMessage = true;
            sensorChanged = true;
          }
          break;
        case MqttTopics.systemStatus:
          _systemStatus = raw;
          break;
        case MqttTopics.systemAlert:
          _lastAlert = raw.isEmpty ? null : raw;
          break;
        case MqttTopics.pompaAir:
          final state = _parseBool(raw);
          if (state != null) {
            _actuators = _actuators.withValue(ActuatorId.waterPump, state);
          }
          break;
      }
    }

    if (sensorChanged) {
      final reading = _buildReading(now);
      _history.add(reading);
      if (_history.length > 240) {
        _history.removeAt(0);
      }
    }

    _emit();
  }

  Future<bool> publishActuator(ActuatorId id, bool on) async {
    final client = _client;
    if (client == null || !_connected) {
      return false;
    }

    final topic = switch (id) {
      ActuatorId.waterPump => MqttTopics.pompaAir,
      ActuatorId.fan => 'ghmonitor/actuator/kipas',
      ActuatorId.light => 'ghmonitor/actuator/lampu',
      ActuatorId.nutrientPump => 'ghmonitor/actuator/pompa_nutrisi',
    };

    final builder = MqttClientPayloadBuilder()..addString(on ? 'ON' : 'OFF');
    client.publishMessage(
      topic,
      MqttQos.atLeastOnce,
      builder.payload!,
      retain: true,
    );

    _actuators = _actuators.withValue(id, on);
    _emit();
    return true;
  }

  SensorReading _buildReading(DateTime timestamp) {
    return SensorReading(
      timestamp: timestamp,
      temperature: _temperature,
      humidity: _humidity,
      ph: _ph,
      tds: _tds,
      turbidity: _turbidity,
      waterLevel: _waterLevel,
      actuators: _actuators,
      dhtSensors: [
        DhtSensorReading(
          sensorId: DhtSensorIds.dht01,
          temperature: _temperature,
          humidity: _humidity,
          timestamp: timestamp,
          online: _connected && _hasAnySensorMessage,
        ),
      ],
      luxMeter: _lux != null
          ? LuxMeterReading(
              lux: _lux!,
              timestamp: timestamp,
              online: _connected,
            )
          : null,
    );
  }

  void _emit({String? error}) {
    if (_disposed) return;

    final now = DateTime.now();
    final latest = _hasAnySensorMessage ? _buildReading(now) : null;

    final snapshot = GreenhouseSnapshot(
      node: NodeInfo(
        id: 'MQTT',
        online: _connected,
        lastSeen: latest?.timestamp ?? (_connected ? now : null),
      ),
      latest: latest,
      history: List<SensorReading>.unmodifiable(_history),
      origin: DataOrigin.api,
      fetchedAt: now,
    );

    onUpdate(
      MqttUpdate(
        connected: _connected,
        snapshot: snapshot,
        systemStatus: _systemStatus,
        alertMessage: _lastAlert,
        error: error,
      ),
    );
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    _subscription = null;
    try {
      _client?.disconnect();
    } catch (_) {}
    _client = null;
    _connected = false;
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
  }
}

double? _parseDouble(String raw) {
  final direct = double.tryParse(raw.replaceAll(',', '.'));
  if (direct != null && direct.isFinite) return direct;

  // Support JSON payloads like {"value": 30.5} or {"suhu": 30.5}.
  try {
    final decoded = jsonDecode(raw);
    if (decoded is num) return decoded.toDouble();
    if (decoded is Map) {
      for (final key in const [
        'value',
        'val',
        'data',
        'suhu',
        'temperature',
        'kelembapan',
        'humidity',
        'ph',
        'tds',
        'turbidity',
        'ketinggian_air',
        'water_level',
        'intensitas_cahaya',
        'lux',
      ]) {
        final candidate = decoded[key];
        if (candidate is num) return candidate.toDouble();
        if (candidate is String) {
          final parsed = double.tryParse(candidate.replaceAll(',', '.'));
          if (parsed != null && parsed.isFinite) return parsed;
        }
      }
    }
  } catch (_) {}

  return null;
}

bool? _parseBool(String raw) {
  final lower = raw.toLowerCase();
  if (lower == 'on' || lower == '1' || lower == 'true' || lower == 'hidup') {
    return true;
  }
  if (lower == 'off' || lower == '0' || lower == 'false' || lower == 'mati') {
    return false;
  }

  try {
    final decoded = jsonDecode(raw);
    if (decoded is bool) return decoded;
    if (decoded is num) return decoded != 0;
    if (decoded is Map) {
      for (final key in const ['state', 'status', 'value', 'on', 'pompa_air']) {
        final v = decoded[key];
        if (v is bool) return v;
        if (v is num) return v != 0;
        if (v is String) return _parseBool(v);
      }
    }
  } catch (_) {}

  return null;
}
