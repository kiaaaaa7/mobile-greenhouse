
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../detection.dart';

// ============================================================
// DETECTION OVERLAY
// ============================================================

class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({
    super.key,
    required this.detections,
    required this.frameSize,
  });

  final List<Detection> detections;
  final Size? frameSize;

  @override
  Widget build(BuildContext context) {
    if (detections.isEmpty) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: CustomPaint(
        painter: DetectionOverlayPainter(
          detections: detections,
          frameSize: frameSize,
        ),
        size: Size.infinite,
      ),
    );
  }
}

// ============================================================
// DETECTION OVERLAY PAINTER
// ============================================================

class DetectionOverlayPainter extends CustomPainter {
  DetectionOverlayPainter({
    required this.detections,
    required this.frameSize,
  });

  final List<Detection> detections;
  final Size? frameSize;

  // ==========================================================
  // PAINT
  // ==========================================================

  @override
  void paint(Canvas canvas, Size size) {
    if (detections.isEmpty || size.isEmpty) {
      return;
    }

    // Actual frame dimensions supplied by the camera stream.
    // A 16:9 fallback is used only when frame dimensions
    // have not been received yet.

    final imageSize = frameSize != null &&
        !frameSize!.isEmpty &&
        frameSize!.width.isFinite &&
        frameSize!.height.isFinite
        ? frameSize!
        : const Size(16, 9);

    // Match the MJPEG image's BoxFit.contain positioning.
    // This prevents boxes from drifting into the letterboxed area.

    final fitted = applyBoxFit(
      BoxFit.contain,
      imageSize,
      size,
    );

    final imageRect = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );

    if (imageRect.isEmpty) {
      return;
    }

    canvas.save();

    // Never draw outside the actual video frame.
    canvas.clipRect(imageRect);

    for (final detection in detections) {
      _paintDetection(
        canvas,
        detection,
        imageRect,
      );
    }

    canvas.restore();
  }

  // ==========================================================
  // PAINT ONE DETECTION
  // ==========================================================

  void _paintDetection(
      Canvas canvas,
      Detection detection,
      Rect imageRect,
      ) {
    // --------------------------------------------------------
    // VALIDATE DETECTION COORDINATES
    // --------------------------------------------------------

    final values = [
      detection.x,
      detection.y,
      detection.width,
      detection.height,
      detection.confidence,
    ];

    if (values.any((value) => !value.isFinite)) {
      return;
    }

    if (detection.width <= 0 || detection.height <= 0) {
      return;
    }

    // --------------------------------------------------------
    // CONVERT NORMALIZED COORDINATES TO PIXELS
    // --------------------------------------------------------

    final rawLeft =
        imageRect.left + detection.x * imageRect.width;

    final rawTop =
        imageRect.top + detection.y * imageRect.height;

    final rawRight =
        rawLeft + detection.width * imageRect.width;

    final rawBottom =
        rawTop + detection.height * imageRect.height;

    // Clamp coordinates so the bounding box stays inside
    // the displayed camera frame.

    final left = rawLeft
        .clamp(imageRect.left, imageRect.right)
        .toDouble();

    final top = rawTop
        .clamp(imageRect.top, imageRect.bottom)
        .toDouble();

    final right = rawRight
        .clamp(imageRect.left, imageRect.right)
        .toDouble();

    final bottom = rawBottom
        .clamp(imageRect.top, imageRect.bottom)
        .toDouble();

    if (right - left < 2 || bottom - top < 2) {
      return;
    }

    final rect = Rect.fromLTRB(
      left,
      top,
      right,
      bottom,
    );

    // --------------------------------------------------------
    // DETECTION COLORS
    // --------------------------------------------------------

    final isPest = detection.isPest;

    final accent = isPest
        ? AppColors.dangerFill
        : AppColors.lime;

    // --------------------------------------------------------
    // DRAW DETECTION FILL
    // --------------------------------------------------------

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        const Radius.circular(7),
      ),
      Paint()
        ..color = accent.withValues(alpha: 0.075)
        ..style = PaintingStyle.fill,
    );

    // --------------------------------------------------------
    // DRAW SOFT BORDER GLOW
    // --------------------------------------------------------

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        const Radius.circular(7),
      ),
      Paint()
        ..color = accent.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          3,
        ),
    );

    // --------------------------------------------------------
    // DRAW CORNER BRACKETS
    // --------------------------------------------------------

    _paintCornerBrackets(
      canvas,
      rect,
      accent,
    );

    // --------------------------------------------------------
    // DRAW LABEL
    // --------------------------------------------------------

    _paintLabel(
      canvas,
      detection,
      rect,
      imageRect,
      accent,
      isPest,
    );
  }

  // ==========================================================
  // CORNER BRACKETS
  // ==========================================================

  void _paintCornerBrackets(
      Canvas canvas,
      Rect rect,
      Color accent,
      ) {
    final cornerLength = math.min(
      14.0,
      math.min(rect.width, rect.height) * 0.28,
    );

    if (cornerLength < 2) return;

    final path = Path()
    // Top-left.
      ..moveTo(rect.left, rect.top + cornerLength)
      ..lineTo(rect.left, rect.top)
      ..lineTo(rect.left + cornerLength, rect.top)

    // Top-right.
      ..moveTo(rect.right - cornerLength, rect.top)
      ..lineTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.top + cornerLength)

    // Bottom-left.
      ..moveTo(rect.left, rect.bottom - cornerLength)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left + cornerLength, rect.bottom)

    // Bottom-right.
      ..moveTo(rect.right - cornerLength, rect.bottom)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.right, rect.bottom - cornerLength);

    // Outer dark contrast.
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Main colored brackets.
    canvas.drawPath(
      path,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  // ==========================================================
  // DETECTION LABEL
  // ==========================================================

  void _paintLabel(
      Canvas canvas,
      Detection detection,
      Rect rect,
      Rect imageRect,
      Color accent,
      bool isPest,
      ) {
    final label =
        '${detection.label} ${detection.confidence.toStringAsFixed(2)}';

    final maxLabelWidth = math.max(
      1.0,
      imageRect.width - 8,
    );

    // Leave room for the small colored indicator.
    final maxTextWidth = math.max(
      1.0,
      maxLabelWidth - 22,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: AppType.inter(
          9,
          weight: 700,
          color: Colors.white,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    );

    textPainter.layout(
      maxWidth: maxTextWidth,
    );

    const horizontalPadding = 8.0;
    const verticalPadding = 4.0;
    const indicatorSpace = 10.0;

    final labelWidth = math.min(
      maxLabelWidth,
      textPainter.width +
          horizontalPadding * 2 +
          indicatorSpace,
    );

    final labelHeight =
        textPainter.height + verticalPadding * 2;

    // --------------------------------------------------------
    // LABEL POSITION
    // --------------------------------------------------------

    // Prefer placing the label above the bounding box.
    // When there is not enough room, place it below instead.

    final aboveTop = rect.top - labelHeight - 3;

    final preferredTop = aboveTop >= imageRect.top
        ? aboveTop
        : rect.bottom + 3;

    final maxTop = math.max(
      imageRect.top,
      imageRect.bottom - labelHeight,
    );

    final labelTop = preferredTop
        .clamp(imageRect.top, maxTop)
        .toDouble();

    final maxLeft = math.max(
      imageRect.left,
      imageRect.right - labelWidth,
    );

    final labelLeft = rect.left
        .clamp(imageRect.left, maxLeft)
        .toDouble();

    final labelRect = Rect.fromLTWH(
      labelLeft,
      labelTop,
      labelWidth,
      labelHeight,
    );

    // --------------------------------------------------------
    // LABEL BACKGROUND
    // --------------------------------------------------------

    final backgroundColor = isPest
        ? AppColors.dangerFill
        : AppColors.ink;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        labelRect,
        const Radius.circular(5),
      ),
      Paint()
        ..color = backgroundColor.withValues(alpha: 0.94),
    );

    // Thin accent border.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        labelRect,
        const Radius.circular(5),
      ),
      Paint()
        ..color = accent.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // --------------------------------------------------------
    // LABEL INDICATOR
    // --------------------------------------------------------

    canvas.drawCircle(
      Offset(
        labelRect.left + 7,
        labelRect.center.dy,
      ),
      2.3,
      Paint()..color = accent,
    );

    // --------------------------------------------------------
    // LABEL TEXT
    // --------------------------------------------------------

    final textX = labelRect.left +
        horizontalPadding +
        indicatorSpace;

    final textY = labelRect.top + verticalPadding;

    textPainter.paint(
      canvas,
      Offset(textX, textY),
    );
  }

  // ==========================================================
  // REPAINT
  // ==========================================================

  @override
  bool shouldRepaint(
      covariant DetectionOverlayPainter oldDelegate,
      ) {
    return oldDelegate.detections != detections ||
        oldDelegate.frameSize != frameSize;
  }
}
