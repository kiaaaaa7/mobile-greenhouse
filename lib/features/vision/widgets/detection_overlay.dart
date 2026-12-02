import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../detection.dart';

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
    if (detections.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        painter: DetectionOverlayPainter(
          detections: detections,
          frameSize: frameSize,
        ),
      ),
    );
  }
}

class DetectionOverlayPainter extends CustomPainter {
  DetectionOverlayPainter({required this.detections, required this.frameSize});

  final List<Detection> detections;
  final Size? frameSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (detections.isEmpty || size.isEmpty) return;
    final imageSize = frameSize != null && !frameSize!.isEmpty
        ? frameSize!
        : const Size(16, 9);
    final fitted = applyBoxFit(BoxFit.contain, imageSize, size);
    final imageRect = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );

    for (final detection in detections) {
      final rect = Rect.fromLTWH(
        imageRect.left + detection.x * imageRect.width,
        imageRect.top + detection.y * imageRect.height,
        detection.width * imageRect.width,
        detection.height * imageRect.height,
      );
      if (rect.width < 2 || rect.height < 2) continue;

      final pest = detection.isPest;
      final stroke = pest ? AppColors.dangerFill : Colors.white;
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = stroke.withValues(alpha: 0.92),
      );
      canvas.drawRect(rect, Paint()..color = stroke.withValues(alpha: 0.09));

      final label =
          '${detection.label} ${detection.confidence.toStringAsFixed(2)}';
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: AppType.inter(
            9.5,
            weight: 600,
            color: Colors.white,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      );
      textPainter.layout(maxWidth: imageRect.width - 8);
      final labelWidth = textPainter.width + 10;
      final labelHeight = textPainter.height + 6;
      final labelTop = rect.top - labelHeight >= imageRect.top
          ? rect.top - labelHeight
          : rect.top;
      final labelLeft = rect.left
          .clamp(imageRect.left, imageRect.right - labelWidth)
          .toDouble();
      final labelRect = Rect.fromLTWH(
        labelLeft,
        labelTop,
        labelWidth,
        labelHeight,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(labelRect, const Radius.circular(4)),
        Paint()
          ..color = pest
              ? AppColors.dangerFill.withValues(alpha: 0.92)
              : AppColors.ink.withValues(alpha: 0.82),
      );
      textPainter.paint(canvas, Offset(labelRect.left + 5, labelRect.top + 3));
    }
  }

  @override
  bool shouldRepaint(DetectionOverlayPainter oldDelegate) {
    return oldDelegate.detections != detections ||
        oldDelegate.frameSize != frameSize;
  }
}
