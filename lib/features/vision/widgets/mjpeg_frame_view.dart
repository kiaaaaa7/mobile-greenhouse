import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Decodes MJPEG frames into a single ui.Image at a time. While a frame is
/// decoding, newer frames replace the pending one instead of queueing up.
class MjpegFrameView extends StatefulWidget {
  const MjpegFrameView({
    super.key,
    required this.frames,
    this.fit = BoxFit.contain,
  });

  final ValueListenable<Uint8List?> frames;
  final BoxFit fit;

  @override
  State<MjpegFrameView> createState() => _MjpegFrameViewState();
}

class _MjpegFrameViewState extends State<MjpegFrameView> {
  ui.Image? _image;
  Uint8List? _pending;
  bool _decoding = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    widget.frames.addListener(_onFrame);
    _onFrame();
  }

  @override
  void didUpdateWidget(MjpegFrameView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frames != widget.frames) {
      oldWidget.frames.removeListener(_onFrame);
      widget.frames.addListener(_onFrame);
      _onFrame();
    }
  }

  void _onFrame() {
    final bytes = widget.frames.value;
    if (bytes == null) {
      if (_image != null) {
        final old = _image;
        setState(() => _image = null);
        WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
      }
      return;
    }
    if (_decoding) {
      _pending = bytes;
      return;
    }
    unawaited(_decode(bytes));
  }

  Future<void> _decode(Uint8List bytes) async {
    _decoding = true;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted || _disposed) {
        frame.image.dispose();
        return;
      }
      final old = _image;
      setState(() => _image = frame.image);
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    } catch (_) {
      // A corrupt frame is skipped; the next full JPEG will replace it.
    } finally {
      _decoding = false;
      final pending = _pending;
      _pending = null;
      if (pending != null && mounted && !_disposed) {
        unawaited(_decode(pending));
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    widget.frames.removeListener(_onFrame);
    _image?.dispose();
    _image = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.expand();
    return RawImage(
      image: image,
      fit: widget.fit,
      filterQuality: FilterQuality.low,
    );
  }
}
