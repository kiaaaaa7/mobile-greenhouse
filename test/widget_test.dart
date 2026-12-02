import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greenhouse_mobile/core/sensors.dart';
import 'package:greenhouse_mobile/core/theme/app_theme.dart';
import 'package:greenhouse_mobile/data/demo_data.dart';
import 'package:greenhouse_mobile/data/greenhouse_repository.dart';
import 'package:greenhouse_mobile/data/models.dart';
import 'package:greenhouse_mobile/data/settings.dart';
import 'package:greenhouse_mobile/features/dashboard/widgets/weather_widget.dart';
import 'package:greenhouse_mobile/features/statistics/stats_math.dart';
import 'package:greenhouse_mobile/features/vision/detection.dart';
import 'package:greenhouse_mobile/features/vision/mjpeg_client.dart';
import 'package:greenhouse_mobile/features/vision/vision_controller.dart';
import 'package:greenhouse_mobile/state/greenhouse_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('demo data', () {
    final source = DemoDataSource(latency: Duration.zero);
    final now = DateTime(2026, 11, 19, 10, 30);

    test('healthy scenario stays inside agronomy thresholds', () {
      final readings = source.readingsFor(
        StatsRange.today,
        DemoScenario.healthy,
        now: now,
      );
      expect(readings, isNotEmpty);
      for (final reading in readings) {
        expect(reading.temperature, inInclusiveRange(18, 32));
        expect(reading.humidity, inInclusiveRange(50, 80));
        expect(reading.ph, inInclusiveRange(5.5, 7.5));
        expect(reading.tds, inInclusiveRange(500, 1500));
        expect(reading.turbidity, inInclusiveRange(0, 10));
        expect(reading.waterLevel, greaterThanOrEqualTo(40));
      }
    });

    test('warning scenario breaks thresholds and water level', () {
      final readings = source.readingsFor(
        StatsRange.today,
        DemoScenario.warning,
        now: now,
      );
      final latest = readings.last;
      expect(latest.temperature, greaterThan(32));
      expect(latest.humidity, lessThan(50));
      expect(latest.ph, greaterThan(7.5));
      expect(latest.turbidity, greaterThan(10));
      expect(WaterLevel.isCritical(latest.waterLevel), isTrue);
    });

    test('stale scenario ends 22 minutes before now', () {
      final readings = source.readingsFor(
        StatsRange.today,
        DemoScenario.stale,
        now: now,
      );
      final latest = readings.last;
      expect(
        now.difference(latest.timestamp).inMinutes,
        greaterThanOrEqualTo(22),
      );
    });

    test('statistics range changes point density', () {
      final day = source.readingsFor(
        StatsRange.today,
        DemoScenario.healthy,
        now: now,
      );
      final week = source.readingsFor(
        StatsRange.week,
        DemoScenario.healthy,
        now: now,
      );
      final month = source.readingsFor(
        StatsRange.month,
        DemoScenario.healthy,
        now: now,
      );
      expect(day.length, greaterThan(200));
      expect(week.length, greaterThan(300));
      expect(month.length, greaterThan(300));
    });

    test('weather demo is labelled and stays realistic', () async {
      final weather = await source.loadWeather(AppSettings.defaults, now: now);
      expect(weather.origin, DataOrigin.demo);
      expect(weather.location, 'Cikutra, Bandung');
      expect(weather.temperature, inInclusiveRange(20, 34));
      expect(weather.humidity, inInclusiveRange(50, 95));
      expect(weather.windSpeed, greaterThan(0));
      expect(weather.description, isNotEmpty);
    });
  });

  group('statistics math', () {
    test('summarises min, average, and max', () {
      final readings = [
        _reading(DateTime(2026, 11, 19, 8), temperature: 20),
        _reading(DateTime(2026, 11, 19, 9), temperature: 24),
        _reading(DateTime(2026, 11, 19, 10), temperature: 28),
      ];
      final summary = StatsMath.summarize(readings, Sensors.temperature);
      expect(summary, isNotNull);
      expect(summary!.min, 20);
      expect(summary.max, 28);
      expect(summary.average, 24);
      expect(summary.count, 3);
    });

    test('downsamples while preserving the time span', () {
      final readings = [
        for (var index = 0; index < 300; index++)
          _reading(
            DateTime(2026, 11, 19).add(Duration(minutes: index * 5)),
            temperature: 20 + index % 10,
          ),
      ];
      final samples = StatsMath.samples(
        readings,
        Sensors.temperature,
        maxPoints: 72,
      );
      expect(samples.length, lessThanOrEqualTo(72));
      expect(samples.first.time.isBefore(readings.first.timestamp), isFalse);
      expect(samples.last.time.isAfter(readings.last.timestamp), isFalse);
    });
  });

  group('settings', () {
    test('persists the BMKG API key with the other settings', () {
      const settings = AppSettings(
        mode: DataSourceMode.api,
        apiBaseUrl: 'http://greenhouse.local:8000',
        bmkgApiKey: 'bmkg-test-key',
        selectedNodeId: 'ESP_02',
      );

      final restored = AppSettings.fromJson(settings.toJson());

      expect(restored.bmkgApiKey, 'bmkg-test-key');
      expect(restored.selectedNodeId, 'ESP_02');
      expect(restored.apiBaseUrl, 'http://greenhouse.local:8000');
    });
  });

  group('REST helpers', () {
    test('url rules accept local HTTP and WebSocket addresses', () {
      expect(UrlRules.validateBase('http://192.168.1.10:8000'), isNull);
      expect(
        UrlRules.validateStream('https://vision.local/video_feed'),
        isNull,
      );
      expect(
        UrlRules.validateSocket('ws://192.168.1.10:8000/detections'),
        isNull,
      );
      expect(UrlRules.validateSocket('http://192.168.1.10/ws'), isNull);
      expect(UrlRules.normalizeSocket('http://host/ws'), 'ws://host/ws');
      expect(UrlRules.validateBase('rtsp://host/stream'), isNotNull);
      expect(UrlRules.validateStream(''), isNotNull);
    });

    test('socket validator allows an empty optional URL', () {
      expect(UrlRules.validateSocket(''), isNull);
    });
  });

  group('REST API contract', () {
    test('combines state, history, and actuator flags', () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/state') {
          return http.Response(
            '''
            {
              "node": {"id": "ESP_01", "online": true, "last_seen": "2026-11-19T10:30:00Z"},
              "reading": {
                "timestamp": "2026-11-19T10:30:00Z",
                "temperature": 27.4,
                "humidity": 66,
                "ph": 6.4,
                "tds": 880,
                "turbidity": 3.2,
                "water_level": 61
              },
              "actuators": {"fan": true, "light": false, "water_pump": true, "nutrient_pump": false}
            }
            ''',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/history') {
          expect(request.url.queryParameters['range'], 'day');
          return http.Response(
            '''
            {
              "readings": [
                {"timestamp": "2026-11-19T10:00:00Z", "temperature": 26.1, "humidity": 68, "ph": 6.3, "tds": 860, "turbidity": 3.4, "water_level": 62},
                {"timestamp": "2026-11-19T10:15:00Z", "temperature": 26.8, "humidity": 67, "ph": 6.35, "tds": 870, "turbidity": 3.3, "water_level": 61.5}
              ]
            }
            ''',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('not found', 404);
      });

      final api = ApiClient(
        baseUrl: 'http://greenhouse.local:8000',
        client: client,
      );
      final snapshot = await api.fetchSnapshot();

      expect(snapshot.origin, DataOrigin.api);
      expect(snapshot.node.id, 'ESP_01');
      expect(snapshot.node.online, isTrue);
      expect(snapshot.latest, isNotNull);
      expect(snapshot.latest!.temperature, 27.4);
      expect(snapshot.latest!.waterLevel, 61);
      expect(snapshot.latest!.actuators.fan, isTrue);
      expect(snapshot.latest!.actuators.waterPump, isTrue);
      expect(snapshot.latest!.actuators.light, isFalse);
      expect(snapshot.history, hasLength(3));
      expect(snapshot.history.last.timestamp, snapshot.latest!.timestamp);
    });

    test('parses statistics usage and sends range parameter', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/history');
        expect(request.url.queryParameters['range'], 'week');
        return http.Response(
          '''
          {
            "readings": [
              {"timestamp": "2026-11-18T08:00:00Z", "temperature": 25, "humidity": 70, "ph": 6.3, "tds": 800, "turbidity": 3, "water_level": 70}
            ],
            "usage": {"fan": 125, "light": 240, "water_pump": 40, "nutrient_pump": 18}
          }
          ''',
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiClient(
        baseUrl: 'http://greenhouse.local:8000',
        client: client,
      );
      final bundle = await api.fetchStatistics(StatsRange.week);

      expect(bundle.origin, DataOrigin.api);
      expect(bundle.readings, hasLength(1));
      expect(bundle.usageMinutes, isNotNull);
      expect(bundle.usageMinutes![ActuatorId.fan], 125);
      expect(bundle.usageMinutes![ActuatorId.nutrientPump], 18);
    });

    test('parses the BMKG weather payload from the API', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/weather');
        expect(request.url.queryParameters['adm4'], '32.73.14.1002');
        return http.Response(
          '''
          {
            "location": {"name": "Cikutra, Bandung"},
            "data": {
              "temperature": 27.6,
              "description": "Cerah Berawan",
              "humidity": 68,
              "wind_speed": 2.4,
              "wind_direction": "Timur Laut",
              "icon": "/storage/icon/cuaca/cerah-berawan.svg",
              "observed_at": "2026-11-20T09:00:00Z"
            }
          }
          ''',
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiClient(
        baseUrl: 'http://greenhouse.local:8000',
        client: client,
      );
      final weather = await api.fetchWeather();

      expect(weather.origin, DataOrigin.api);
      expect(weather.location, 'Cikutra, Bandung');
      expect(weather.temperature, 27.6);
      expect(weather.description, 'Cerah Berawan');
      expect(weather.humidity, 68);
      expect(weather.windSpeed, 2.4);
      expect(weather.windDirection, 'Timur Laut');
      expect(
        weather.iconUrl,
        'http://greenhouse.local:8000/storage/icon/cuaca/cerah-berawan.svg',
      );
      expect(weather.observedAt, isNotNull);
    });

    test('sends x-api-key and parses the API Indonesia BMKG payload', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          '''
          {
            "data": [
              {
                "adm4": "32.73.14.1002",
                "provinsi": "Jawa Barat",
                "kotkab": "Kota Bandung",
                "kecamatan": "Cibeunying Kidul",
                "desa": "Cikutra",
                "local_datetime": "2026-11-20 20:00:00",
                "weather_desc": "Cerah Berawan",
                "temperature_c": 27,
                "humidity_percent": 68,
                "wind_direction": "E",
                "wind_speed": 3.5,
                "source": "BMKG"
              }
            ]
          }
          ''',
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiClient(
        baseUrl: '',
        bmkgApiKey: 'test_api_key_123',
        client: client,
      );
      final weather = await api.fetchWeather();

      expect(captured.url.host, 'use.apiindonesia.id');
      expect(captured.headers['x-api-key'], 'test_api_key_123');
      expect(weather.location, 'Cikutra, Bandung');
      expect(weather.temperature, 27);
      expect(weather.description, 'Cerah Berawan');
      expect(weather.humidity, 68);
      expect(weather.windSpeed, 3.5);
      expect(weather.windDirection, 'E');
      expect(weather.observedAt, isNotNull);
    });

    test('parses the public BMKG forecast payload', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'api.bmkg.go.id');
        return http.Response(
          '''
          {
            "lokasi": {"desa": "Cikutra", "kotkab": "Kota Bandung"},
            "data": [
              {
                "lokasi": {"desa": "Cikutra", "kotkab": "Kota Bandung"},
                "cuaca": [[{
                  "t": 21,
                  "hu": 95,
                  "weather_desc": "Berawan",
                  "ws": 2.1,
                  "wd": "NE",
                  "local_datetime": "2026-11-20 20:00:00",
                  "image": "https://api-apps.bmkg.go.id/storage/icon/cuaca/berawan-pm.svg"
                }]]
              }
            ]
          }
          ''',
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiClient(baseUrl: '', client: client);
      final weather = await api.fetchWeather();

      expect(weather.location, 'Cikutra, Bandung');
      expect(weather.temperature, 21);
      expect(weather.description, 'Berawan');
      expect(weather.humidity, 95);
      expect(weather.windSpeed, 2.1);
      expect(weather.windDirection, 'NE');
      expect(
        weather.iconUrl,
        'https://api-apps.bmkg.go.id/storage/icon/cuaca/berawan-pm.svg',
      );
      expect(weather.observedAt, isNotNull);
    });

    test('surfaces the API Indonesia error envelope', () async {
      final client = MockClient(
        (request) async => http.Response(
          '{"is_success": false, "message": "API key tidak valid"}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final api = ApiClient(baseUrl: '', bmkgApiKey: 'bad-key', client: client);

      await expectLater(
        api.fetchWeather(),
        throwsA(
          isA<GreenhouseApiException>().having(
            (error) => error.message,
            'message',
            contains('API key tidak valid'),
          ),
        ),
      );
    });

    test('rejects weather payload without a temperature', () async {
      final client = MockClient(
        (request) async => http.Response(
          '{"description":"Cerah Berawan"}',
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final api = ApiClient(
        baseUrl: 'http://greenhouse.local:8000',
        client: client,
      );

      await expectLater(
        api.fetchWeather(),
        throwsA(
          isA<GreenhouseApiException>().having(
            (error) => error.message,
            'message',
            contains('suhu'),
          ),
        ),
      );
    });

    test('posts actuator commands using the documented payload', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{}', 200);
      });

      final api = ApiClient(
        baseUrl: 'http://greenhouse.local:8000',
        client: client,
      );
      await api.setActuator(ActuatorId.waterPump, true);

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/actuator');
      final contentType = captured.headers.entries
          .firstWhere((entry) => entry.key.toLowerCase() == 'content-type')
          .value;
      expect(contentType, startsWith('application/json'));
      expect(captured.body, contains('"id":"water_pump"'));
      expect(captured.body, contains('"on":true'));
    });

    test('reports non-success API responses as Indonesian errors', () async {
      final client = MockClient((request) async => http.Response('nope', 503));
      final api = ApiClient(
        baseUrl: 'http://greenhouse.local:8000',
        client: client,
      );

      await expectLater(
        api.fetchSnapshot(),
        throwsA(
          isA<GreenhouseApiException>().having(
            (error) => error.message,
            'message',
            contains('503'),
          ),
        ),
      );
    });
  });

  group('weather widget', () {
    test(
      'demo mode falls back to simulated weather when BMKG is offline',
      () async {
        final settings = SettingsController(initial: AppSettings.defaults);
        final client = MockClient(
          (request) async => throw http.ClientException('offline'),
        );
        final state = GreenhouseState(
          settings: settings,
          demoSource: DemoDataSource(latency: Duration.zero),
          httpClient: client,
        );
        addTearDown(state.dispose);

        await state.refreshWeather();

        expect(state.weather, isNotNull);
        expect(state.weather!.origin, DataOrigin.demo);
        expect(state.weatherError, isNotNull);
      },
    );

    testWidgets('renders on a narrow phone without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final settings = SettingsController(initial: AppSettings.defaults);
      final client = MockClient((request) async {
        return http.Response(
          '''
          {
            "lokasi": {"desa": "Cikutra", "kotkab": "Kota Bandung"},
            "data": [
              {
                "lokasi": {"desa": "Cikutra", "kotkab": "Kota Bandung"},
                "cuaca": [[{
                  "t": 27.0,
                  "hu": 70,
                  "weather_desc": "Cerah Berawan",
                  "ws": 2.4,
                  "wd": "NE",
                  "local_datetime": "2026-11-20 20:00:00",
                  "image": "https://api-apps.bmkg.go.id/storage/icon/cuaca/cerah-berawan-pm.svg"
                }]]
              }
            ]
          }
          ''',
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final state = GreenhouseState(
        settings: settings,
        demoSource: DemoDataSource(latency: Duration.zero),
        httpClient: client,
      );
      addTearDown(state.dispose);
      await state.refreshWeather();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: WeatherWidget(state: state),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cikutra, Bandung'), findsOneWidget);
      expect(find.text('Cerah Berawan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('vision metadata', () {
    test('parses normalised boxes and percentage confidence', () {
      final detections = DetectionParser.parse({
        'detections': [
          {
            'label': 'ulat',
            'confidence': 91,
            'box': [0.1, 0.2, 0.3, 0.4],
          },
        ],
      });
      expect(detections, hasLength(1));
      expect(detections.first.label, 'ulat');
      expect(detections.first.confidence, closeTo(0.91, 0.0001));
      expect(detections.first.isPest, isTrue);
      expect(detections.first.x, 0.1);
      expect(detections.first.width, 0.3);
    });

    test('converts pixel boxes using frame dimensions', () {
      final detections = DetectionParser.parse(
        [
          {
            'class_name': 'daun',
            'score': 0.88,
            'bbox': [100, 50, 300, 250],
            'format': 'xywh',
          },
        ],
        frameWidth: 800,
        frameHeight: 600,
      );
      expect(detections, hasLength(1));
      expect(detections.first.x, closeTo(0.125, 0.0001));
      expect(detections.first.y, closeTo(0.0833, 0.001));
      expect(detections.first.width, closeTo(0.375, 0.0001));
      expect(detections.first.height, closeTo(0.4167, 0.001));
      expect(detections.first.isPest, isFalse);
    });

    test('converts pixel xyxy boxes explicitly', () {
      final detections = DetectionParser.parse({
        'frame_width': 800,
        'frame_height': 600,
        'detections': [
          {
            'label': 'kutu',
            'confidence': 0.7,
            'bbox': [100, 50, 300, 250],
            'format': 'xyxy',
          },
        ],
      });
      expect(detections, hasLength(1));
      expect(detections.first.width, closeTo(0.25, 0.0001));
      expect(detections.first.height, closeTo(0.3333, 0.001));
    });
  });

  group('MJPEG plumbing', () {
    test('splits concatenated JPEG frames and ignores multipart headers', () {
      final splitter = JpegFrameSplitter();
      final first = _fakeJpeg([1, 2, 3]);
      final second = _fakeJpeg([4, 5, 6]);
      final header = '--frame\r\nContent-Type: image/jpeg\r\n\r\n'.codeUnits;
      final frames = splitter.addChunk([
        ...header,
        ...first,
        ...header,
        ...second,
      ]);
      expect(frames, hasLength(2));
      expect(frames.first, first);
      expect(frames.last, second);
    });

    test('keeps an incomplete frame buffered until its end marker arrives', () {
      final splitter = JpegFrameSplitter();
      final jpeg = _fakeJpeg([9, 9, 9]);
      final firstHalf = splitter.addChunk(jpeg.sublist(0, 4));
      expect(firstHalf, isEmpty);
      final secondHalf = splitter.addChunk(jpeg.sublist(4));
      expect(secondHalf, hasLength(1));
      expect(secondHalf.single, jpeg);
    });

    test('reads JPEG dimensions from the start-of-frame marker', () {
      final size = readJpegSize(_jpegWithSize(800, 600));
      expect(size, const Size(800, 600));
    });
  });
}

SensorReading _reading(DateTime time, {required double temperature}) {
  return SensorReading(
    timestamp: time,
    temperature: temperature,
    humidity: 65,
    ph: 6.3,
    tds: 900,
    turbidity: 4,
    waterLevel: 60,
  );
}

Uint8List _fakeJpeg(List<int> payload) {
  return Uint8List.fromList([0xFF, 0xD8, ...payload, 0xFF, 0xD9]);
}

Uint8List _jpegWithSize(int width, int height) {
  return Uint8List.fromList([
    0xFF,
    0xD8,
    0xFF,
    0xC0,
    0x00,
    0x11,
    0x08,
    (height >> 8) & 0xFF,
    height & 0xFF,
    (width >> 8) & 0xFF,
    width & 0xFF,
    0x03,
    0x01,
    0x11,
    0x00,
    0x02,
    0x11,
    0x01,
    0x03,
    0x11,
    0x01,
    0xFF,
    0xD9,
  ]);
}
