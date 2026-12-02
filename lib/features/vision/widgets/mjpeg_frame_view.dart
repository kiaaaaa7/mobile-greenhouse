
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// ============================================================
// MJPEG FRAME VIEW
//
// Decodes MJPEG frames into a single ui.Image at a time.
//
// While a frame is decoding, newer frames replace the pending
// frame instead of creating an unbounded decoding queue.
// ============================================================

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

// ============================================================
// MJPEG FRAME VIEW STATE
// ============================================================

class _MjpegFrameViewState extends State<MjpegFrameView> {
  ui.Image? _image;

  // Only the latest waiting frame is retained.
  Uint8List? _pendingFrame;

  // Prevent concurrent decoding operations.
  bool _decoding = false;

  // Protect asynchronous work after dispose.
  bool _disposed = false;

  // Identifies the current stream generation.
  //
  // When the stream is reset or cleared, old decoding results
  // are discarded instead of being displayed.
  int _generation = 0;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    widget.frames.addListener(_onFrame);

    _onFrame();
  }

  // ==========================================================
  // UPDATE FRAME SOURCE
  // ==========================================================

  @override
  void didUpdateWidget(MjpegFrameView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.frames != widget.frames) {
      oldWidget.frames.removeListener(_onFrame);

      // Invalidate pending and in-progress frames from the
      // previous source.
      _resetFrameState();

      widget.frames.addListener(_onFrame);

      // Read the latest frame from the new source.
      _onFrame();
    }
  }

  // ==========================================================
  // FRAME LISTENER
  // ==========================================================

  void _onFrame() {
    if (_disposed) return;

    final bytes = widget.frames.value;

    // --------------------------------------------------------
    // STREAM CLEARED
    // --------------------------------------------------------

    if (bytes == null) {
      _generation++;
      _pendingFrame = null;

      _clearImage();

      return;
    }

    // --------------------------------------------------------
    // RECEIVE NEW FRAME
    // --------------------------------------------------------

    // Replace any older pending frame.
    //
    // This prevents the decoder from accumulating a backlog
    // when the camera produces frames faster than they decode.

    _pendingFrame = bytes;

    if (_decoding) return;

    unawaited(_decodePendingFrames());
  }

  // ==========================================================
  // DECODE PENDING FRAMES
  // ==========================================================

  Future<void> _decodePendingFrames() async {
    if (_decoding || _disposed) return;

    _decoding = true;

    try {
      while (!_disposed) {
        final bytes = _pendingFrame;

        if (bytes == null) {
          break;
        }

        // Remove the current pending frame.
        // New incoming frames can now replace the next one.
        _pendingFrame = null;

        final generation = _generation;

        ui.Codec? codec;

        try {
          // ----------------------------------------------
          // DECODE JPEG
          // ----------------------------------------------

          codec = await ui.instantiateImageCodec(bytes);

          final frame = await codec.getNextFrame();

          final decodedImage = frame.image;

          // ----------------------------------------------
          // DISCARD STALE FRAMES
          // ----------------------------------------------

          if (_disposed || generation != _generation) {
            decodedImage.dispose();
            continue;
          }

          // ----------------------------------------------
          // DISPLAY NEW FRAME
          // ----------------------------------------------

          _setImage(decodedImage);
        } catch (_) {
          // Corrupted or incomplete JPEG frames are skipped.
          // The previous valid image remains visible.
        } finally {
          codec?.dispose();
        }

        // Continue with the latest pending frame.
      }
    } finally {
      _decoding = false;

      // A frame may have arrived while the decoder was
      // finishing its previous operation.
      //
      // Start another decoding cycle when necessary.

      if (_pendingFrame != null && !_disposed) {
        unawaited(_decodePendingFrames());
      }
    }
  }

  // ==========================================================
  // UPDATE DISPLAY IMAGE
  // ==========================================================

  void _setImage(ui.Image image) {
    if (!mounted || _disposed) {
      image.dispose();
      return;
    }

    final previous = _image;

    setState(() {
      _image = image;
    });

    _disposeAfterFrame(previous);
  }

  // ==========================================================
  // CLEAR CURRENT IMAGE
  // ==========================================================

  void _clearImage() {
    final previous = _image;

    if (previous == null) return;

    if (mounted && !_disposed) {
      setState(() {
        _image = null;
      });
    } else {
      _image = null;
    }

    _disposeAfterFrame(previous);
  }

  // ==========================================================
  // RESET STREAM STATE
  // ==========================================================

  void _resetFrameState() {
    _generation++;

    _pendingFrame = null;

    final previous = _image;
    _image = null;

    // didUpdateWidget already causes a rebuild, so an
    // additional setState call is unnecessary here.

    _disposeAfterFrame(previous);
  }

  // ==========================================================
  // SAFE IMAGE DISPOSAL
  // ==========================================================

  void _disposeAfterFrame(ui.Image? image) {
    if (image == null) return;

    // Keep the previous image alive until the current frame
    // has completed its rendering cycle.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      image.dispose();
    });
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _disposed = true;

    // Invalidate every asynchronous decoding operation.
    _generation++;

    // Remove the notifier listener.
    widget.frames.removeListener(_onFrame);

    // Clear pending memory.
    _pendingFrame = null;

    // Release the currently displayed image.
    _image?.dispose();
    _image = null;

    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final image = _image;

    if (image == null) {
      return const SizedBox.expand();
    }

    return RawImage(
      image: image,
      fit: widget.fit,
      filterQuality: FilterQuality.low,
    );
  }
}
