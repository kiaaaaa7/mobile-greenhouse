import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class VisionException implements Exception {
  const VisionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Extracts complete JPEG images from a chunked MJPEG stream by scanning for
/// SOI and EOI markers. Multipart headers between frames are ignored.
class JpegFrameSplitter {
  JpegFrameSplitter({this.maxBufferBytes = 4 * 1024 * 1024});

  final int maxBufferBytes;
  final List<int> _buffer = <int>[];

  int get bufferedBytes => _buffer.length;

  List<Uint8List> addChunk(List<int> chunk) {
    if (chunk.isNotEmpty) _buffer.addAll(chunk);
    final frames = <Uint8List>[];

    while (true) {
      final start = _findMarker(0xFF, 0xD8, from: 0);
      if (start < 0) {
        if (_buffer.length > 1) {
          _buffer.removeRange(0, _buffer.length - 1);
        }
        break;
      }
      if (start > 0) _buffer.removeRange(0, start);

      final end = _findMarker(0xFF, 0xD9, from: 2);
      if (end < 0) break;

      frames.add(Uint8List.fromList(_buffer.sublist(0, end + 2)));
      _buffer.removeRange(0, end + 2);
    }

    if (_buffer.length > maxBufferBytes) {
      _buffer.clear();
    }
    return frames;
  }

  void reset() => _buffer.clear();

  int _findMarker(int first, int second, {required int from}) {
    for (var index = from; index < _buffer.length - 1; index++) {
      if (_buffer[index] == first && _buffer[index + 1] == second) {
        return index;
      }
    }
    return -1;
  }
}

typedef FrameBytesCallback = void Function(Uint8List bytes);
typedef VisionErrorCallback = void Function(VisionException error);

class MjpegClient {
  MjpegClient({required this.uri, this.timeout = const Duration(seconds: 10)});

  final Uri uri;
  final Duration timeout;

  http.Client? _client;
  StreamSubscription<List<int>>? _subscription;
  bool _stopped = false;
  bool _connectionAnnounced = false;

  Future<void> start({
    required FrameBytesCallback onFrame,
    required void Function() onConnected,
    required VisionErrorCallback onError,
  }) async {
    _stopped = false;
    _connectionAnnounced = false;
    final splitter = JpegFrameSplitter();
    final client = http.Client();
    _client = client;

    try {
      final request = http.Request('GET', uri);
      request.headers['Accept'] = 'multipart/x-mixed-replace, image/jpeg, */*';
      final response = await client.send(request).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw VisionException(
          'Server stream mengembalikan status ${response.statusCode}.',
        );
      }
      if (_stopped) return;

      _subscription = response.stream.listen(
        (chunk) {
          if (_stopped) return;
          if (!_connectionAnnounced) {
            _connectionAnnounced = true;
            onConnected();
          }
          for (final frame in splitter.addChunk(chunk)) {
            onFrame(frame);
          }
        },
        onError: (Object error) {
          if (_stopped) return;
          onError(_mapError(error, uri));
        },
        onDone: () {
          if (_stopped) return;
          onError(
            const VisionException(
              'Stream MJPEG berhenti. Periksa apakah server masih berjalan.',
            ),
          );
        },
        cancelOnError: true,
      );
    } on VisionException {
      rethrow;
    } on TimeoutException {
      throw const VisionException(
        'Server stream tidak merespons dalam batas waktu. Periksa URL dan jaringan.',
      );
    } on http.ClientException {
      throw VisionException(
        'Tidak dapat terhubung ke ${uri.host}. Periksa URL stream dan jaringan.',
      );
    } catch (error) {
      throw _mapError(error, uri);
    }
  }

  Future<void> stop() async {
    _stopped = true;
    await _subscription?.cancel();
    _subscription = null;
    _client?.close();
    _client = null;
  }

  VisionException _mapError(Object error, Uri uri) {
    if (error is VisionException) return error;
    final text = error.toString().toLowerCase();
    if (text.contains('socket') || text.contains('connection')) {
      return VisionException(
        'Koneksi ke ${uri.host} terputus. Periksa server dan jaringan.',
      );
    }
    return const VisionException(
      'Stream kamera gagal dibaca. Periksa format MJPEG dari server.',
    );
  }
}
