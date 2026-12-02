import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../data/settings.dart';
import 'detection.dart';
import 'mjpeg_client.dart';

enum VisionLinkStatus { idle, connecting, live, error }

class VisionController extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  VisionController({required AppSettings settings}) : _settings = settings;

  AppSettings _settings;
  bool _active = false;
  bool _disposed = false;
  int _generation = 0;

  MjpegClient? _mjpeg;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _socketSubscription;
  Timer? _fpsTimer;

  int _framesThisSecond = 0;

  VisionLinkStatus _streamStatus = VisionLinkStatus.idle;
  VisionLinkStatus _detectionStatus = VisionLinkStatus.idle;
  String? _streamError;
  String? _detectionError;
  List<Detection> _detections = const [];
  DateTime? _lastMetadataAt;

  final ValueNotifier<Uint8List?> frame = ValueNotifier(null);
  final ValueNotifier<Size?> frameSize = ValueNotifier(null);
  final ValueNotifier<int> fps = ValueNotifier(0);

  AppSettings get settings => _settings;
  VisionLinkStatus get streamStatus => _streamStatus;
  VisionLinkStatus get detectionStatus => _detectionStatus;
  String? get streamError => _streamError;
  String? get detectionError => _detectionError;
  List<Detection> get detections => _detections;
  DateTime? get lastMetadataAt => _lastMetadataAt;
  bool get hasStream => _settings.hasVisionStream;
  bool get hasMetadata => _settings.hasVisionSocket;
  bool get isLive => _streamStatus == VisionLinkStatus.live;

  Future<void> setActive(bool value) async {
    if (_active == value) return;
    _active = value;
    if (value) {
      await _start();
    } else {
      await _stop();
    }
  }

  void updateSettings(AppSettings next) {
    final changed =
        next.normalizedVisionStreamUrl != _settings.normalizedVisionStreamUrl ||
        next.normalizedVisionSocketUrl != _settings.normalizedVisionSocketUrl;
    if (!changed) return;
    _settings = next;
    if (_active) {
      unawaited(_start());
    } else {
      _streamStatus = VisionLinkStatus.idle;
      _detectionStatus = VisionLinkStatus.idle;
      _streamError = null;
      _detectionError = null;
      _safeNotify();
    }
  }

  Future<void> retry() async {
    if (!_active) return;
    await _start();
  }

  Future<void> _start() async {
    await _stop(notify: false);
    if (_disposed || !_active) return;

    final generation = ++_generation;
    _streamError = null;
    _detectionError = null;
    _detections = const [];
    _lastMetadataAt = null;
    _framesThisSecond = 0;
    fps.value = 0;
    frame.value = null;
    frameSize.value = null;

    if (!_settings.hasVisionStream) {
      _streamStatus = VisionLinkStatus.idle;
      _detectionStatus = VisionLinkStatus.idle;
      _safeNotify();
      return;
    }

    _streamStatus = VisionLinkStatus.connecting;
    _detectionStatus = _settings.hasVisionSocket
        ? VisionLinkStatus.connecting
        : VisionLinkStatus.idle;

    _fpsTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final count = _framesThisSecond;
      _framesThisSecond = 0;
      if (count != fps.value) fps.value = count;
    });

    _safeNotify();
    unawaited(_connectStream(generation));
    if (_settings.hasVisionSocket) {
      unawaited(_connectSocket(generation));
    }
  }

  Future<void> _connectStream(int generation) async {
    final uri = Uri.tryParse(_settings.normalizedVisionStreamUrl);
    if (uri == null) {
      _streamStatus = VisionLinkStatus.error;
      _streamError = 'URL stream MJPEG tidak valid.';
      _safeNotify();
      return;
    }

    final client = MjpegClient(uri: uri);
    _mjpeg = client;
    try {
      await client.start(
        onConnected: () {
          if (_disposed || generation != _generation) return;
          _streamStatus = VisionLinkStatus.live;
          _streamError = null;
          _safeNotify();
        },
        onFrame: (bytes) {
          if (_disposed || generation != _generation || !_active) return;
          frame.value = bytes;
          _framesThisSecond++;
          final size = readJpegSize(bytes);
          if (size != null && size != frameSize.value) {
            frameSize.value = size;
          }
        },
        onError: (error) {
          if (_disposed || generation != _generation) return;
          _streamStatus = VisionLinkStatus.error;
          _streamError = error.message;
          _safeNotify();
        },
      );
    } on VisionException catch (error) {
      if (_disposed || generation != _generation) return;
      _streamStatus = VisionLinkStatus.error;
      _streamError = error.message;
      _safeNotify();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _streamStatus = VisionLinkStatus.error;
      _streamError =
          'Stream kamera gagal dibuka. Periksa URL dan format MJPEG server.';
      _safeNotify();
    }
  }

  Future<void> _connectSocket(int generation) async {
    final uri = Uri.tryParse(_settings.normalizedVisionSocketUrl);
    if (uri == null) {
      _detectionStatus = VisionLinkStatus.error;
      _detectionError = 'URL WebSocket metadata tidak valid.';
      _safeNotify();
      return;
    }

    final channel = WebSocketChannel.connect(uri);
    _channel = channel;
    try {
      await channel.ready.timeout(const Duration(seconds: 8));
      if (_disposed || generation != _generation || !_active) {
        await channel.sink.close();
        return;
      }
      _detectionStatus = VisionLinkStatus.live;
      _detectionError = null;
      _safeNotify();

      _socketSubscription = channel.stream.listen(
        (message) {
          if (_disposed || generation != _generation) return;
          _handleMessage(message);
        },
        onError: (Object error) {
          if (_disposed || generation != _generation) return;
          _detectionStatus = VisionLinkStatus.error;
          _detectionError =
              'Koneksi metadata terputus. Periksa server deteksi.';
          _detections = const [];
          _safeNotify();
        },
        onDone: () {
          if (_disposed || generation != _generation) return;
          if (_detectionStatus == VisionLinkStatus.live) {
            _detectionStatus = VisionLinkStatus.error;
            _detectionError = 'Server menutup koneksi metadata.';
            _detections = const [];
            _safeNotify();
          }
        },
        cancelOnError: true,
      );
    } on TimeoutException {
      if (_disposed || generation != _generation) return;
      _detectionStatus = VisionLinkStatus.error;
      _detectionError = 'Metadata WebSocket tidak merespons dalam 8 detik.';
      _safeNotify();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      _detectionStatus = VisionLinkStatus.error;
      _detectionError =
          'Tidak dapat terhubung ke WebSocket metadata. Periksa URL.';
      _safeNotify();
    }
  }

  void _handleMessage(dynamic message) {
    final String text;
    if (message is String) {
      text = message;
    } else if (message is List<int>) {
      try {
        text = utf8.decode(message);
      } catch (_) {
        return;
      }
    } else {
      return;
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return;
    }

    final size = frameSize.value;
    final detections = DetectionParser.parse(
      decoded,
      frameWidth: size?.width.round(),
      frameHeight: size?.height.round(),
    );
    _detections = List.unmodifiable(detections);
    _lastMetadataAt = DateTime.now();
    _safeNotify();
  }

  Future<void> _stop({bool notify = true}) async {
    _generation++;
    _fpsTimer?.cancel();
    _fpsTimer = null;
    _framesThisSecond = 0;
    fps.value = 0;

    final client = _mjpeg;
    _mjpeg = null;
    await client?.stop();

    final subscription = _socketSubscription;
    _socketSubscription = null;
    await subscription?.cancel();

    final channel = _channel;
    _channel = null;
    await channel?.sink.close();

    _detections = const [];
    _lastMetadataAt = null;
    _streamStatus = VisionLinkStatus.idle;
    _detectionStatus = VisionLinkStatus.idle;
    _streamError = null;
    _detectionError = null;
    if (notify) _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _active = false;
    unawaited(_stop(notify: false));
    frame.dispose();
    frameSize.dispose();
    fps.dispose();
    super.dispose();
  }
}

/// Reads the JPEG frame size from the SOF marker without decoding pixels.
Size? readJpegSize(Uint8List bytes) {
  var offset = 2;
  while (offset + 9 < bytes.length) {
    if (bytes[offset] != 0xFF) {
      offset++;
      continue;
    }
    final marker = bytes[offset + 1];
    if (marker == 0xD8 ||
        marker == 0xD9 ||
        marker == 0x01 ||
        (marker >= 0xD0 && marker <= 0xD7)) {
      offset += 2;
      continue;
    }
    if (offset + 3 >= bytes.length) break;
    final length = (bytes[offset + 2] << 8) | bytes[offset + 3];
    if (length < 2) break;
    final isStartOfFrame =
        marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC;
    if (isStartOfFrame) {
      if (offset + 8 >= bytes.length) break;
      final height = (bytes[offset + 5] << 8) | bytes[offset + 6];
      final width = (bytes[offset + 7] << 8) | bytes[offset + 8];
      if (width > 0 && height > 0) {
        return Size(width.toDouble(), height.toDouble());
      }
      return null;
    }
    offset += 2 + length;
  }
  return null;
}
