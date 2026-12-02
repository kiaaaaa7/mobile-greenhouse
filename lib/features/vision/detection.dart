class Detection {
  const Detection({
    required this.label,
    required this.confidence,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final String label;
  final double confidence;
  final double x;
  final double y;
  final double width;
  final double height;

  bool get isPest {
    final value = label.toLowerCase();
    const markers = [
      'hama',
      'serangga',
      'ulat',
      'kutu',
      'thrips',
      'aphid',
      'pest',
      'insect',
      'mite',
      'worm',
      'larva',
    ];
    return markers.any(value.contains);
  }
}

abstract final class DetectionParser {
  static List<Detection> parse(
    dynamic payload, {
    int? frameWidth,
    int? frameHeight,
  }) {
    final root = payload;
    var width = frameWidth;
    var height = frameHeight;
    dynamic rawList;

    if (root is List) {
      rawList = root;
    } else if (root is Map) {
      rawList =
          root['detections'] ??
          root['objects'] ??
          root['predictions'] ??
          root['data'];
      width = _intValue(root['frame_width']) ?? width;
      height = _intValue(root['frame_height']) ?? height;
    }

    if (rawList is! List) return const [];
    final result = <Detection>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final detection = _parseOne(
        item.map((key, value) => MapEntry(key.toString(), value)),
        frameWidth: width,
        frameHeight: height,
      );
      if (detection != null) result.add(detection);
      if (result.length >= 20) break;
    }
    return result;
  }

  static Detection? _parseOne(
    Map<String, dynamic> item, {
    int? frameWidth,
    int? frameHeight,
  }) {
    final label =
        (item['label'] ??
                item['class_name'] ??
                item['class'] ??
                item['name'] ??
                'Objek')
            .toString()
            .trim();
    final confidence = _confidence(
      item['confidence'] ?? item['score'] ?? item['conf'],
    );
    final box = _box(item, frameWidth: frameWidth, frameHeight: frameHeight);
    if (box == null) return null;
    return Detection(
      label: label.isEmpty ? 'Objek' : label,
      confidence: confidence,
      x: box.$1,
      y: box.$2,
      width: box.$3,
      height: box.$4,
    );
  }

  static (double, double, double, double)? _box(
    Map<String, dynamic> item, {
    int? frameWidth,
    int? frameHeight,
  }) {
    final raw = item['box'] ?? item['bbox'] ?? item['bounds'];
    final format = item['format']?.toString().toLowerCase() ?? 'xywh';
    double? x;
    double? y;
    double? w;
    double? h;

    if (raw is List && raw.length >= 4) {
      x = _doubleValue(raw[0]);
      y = _doubleValue(raw[1]);
      final third = _doubleValue(raw[2]);
      final fourth = _doubleValue(raw[3]);
      if (format.contains('xyxy')) {
        if (x != null && y != null && third != null && fourth != null) {
          w = third - x;
          h = fourth - y;
        }
      } else {
        w = third;
        h = fourth;
      }
    } else if (raw is Map) {
      final map = raw.map((key, value) => MapEntry(key.toString(), value));
      if (map.containsKey('x1') && map.containsKey('y1')) {
        final x1 = _doubleValue(map['x1']) ?? 0;
        final y1 = _doubleValue(map['y1']) ?? 0;
        final x2 = _doubleValue(map['x2']) ?? 0;
        final y2 = _doubleValue(map['y2']) ?? 0;
        x = x1;
        y = y1;
        w = x2 - x1;
        h = y2 - y1;
      } else {
        x = _doubleValue(map['x']);
        y = _doubleValue(map['y']);
        w = _doubleValue(map['w'] ?? map['width']);
        h = _doubleValue(map['h'] ?? map['height']);
      }
    } else {
      x = _doubleValue(item['x']);
      y = _doubleValue(item['y']);
      w = _doubleValue(item['w'] ?? item['width']);
      h = _doubleValue(item['h'] ?? item['height']);
    }

    if (x == null || y == null || w == null || h == null) return null;
    if (w <= 0 || h <= 0) return null;

    final looksNormalized =
        x >= 0 && y >= 0 && x <= 1.2 && y <= 1.2 && w <= 1.2 && h <= 1.2;
    if (!looksNormalized) {
      final width = frameWidth;
      final height = frameHeight;
      if (width == null || height == null || width <= 0 || height <= 0) {
        return null;
      }
      x = x / width;
      y = y / height;
      w = w / width;
      h = h / height;
    }

    x = x.clamp(0.0, 1.0);
    y = y.clamp(0.0, 1.0);
    w = w.clamp(0.0, 1.0 - x);
    h = h.clamp(0.0, 1.0 - y);
    if (w < 0.002 || h < 0.002) return null;
    return (x, y, w, h);
  }

  static double _confidence(dynamic value) {
    final parsed = _doubleValue(value) ?? 0;
    if (parsed > 1 && parsed <= 100) return (parsed / 100).clamp(0.0, 1.0);
    return parsed.clamp(0.0, 1.0);
  }

  static double? _doubleValue(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _intValue(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
