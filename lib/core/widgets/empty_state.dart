
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'press_scale.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final showAction = actionLabel != null && onAction != null;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Organic illustration.
          SizedBox(
            width: 148,
            height: 136,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Soft ambient shadow.
                Positioned(
                  bottom: 5,
                  child: Container(
                    width: 82,
                    height: 15,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      color: AppColors.leaf.withValues(alpha: 0.12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.leaf.withValues(alpha: 0.10),
                          blurRadius: 18,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),

                // Main abstract botanical artwork.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _EmptyStateArtworkPainter(),
                  ),
                ),

                // Layered organic background.
                Transform.rotate(
                  angle: -0.10,
                  child: Container(
                    width: 82,
                    height: 78,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(34),
                        topRight: Radius.circular(25),
                        bottomRight: Radius.circular(38),
                        bottomLeft: Radius.circular(25),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.leafLight,
                          AppColors.cream,
                          AppColors.leafLight.withValues(alpha: 0.85),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.leafDark.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.85),
                          blurRadius: 5,
                          offset: const Offset(-3, -3),
                        ),
                      ],
                    ),
                  ),
                ),

                // Main icon surface.
                Transform.rotate(
                  angle: 0.055,
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(23),
                        topRight: Radius.circular(19),
                        bottomRight: Radius.circular(25),
                        bottomLeft: Radius.circular(17),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white,
                          AppColors.leafLight,
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.95),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.leafDark.withValues(alpha: 0.10),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: 29,
                      color: AppColors.leafDark,
                    ),
                  ),
                ),

                // Floating decorative details.
                Positioned(
                  top: 13,
                  right: 20,
                  child: _DecorationDot(
                    size: 10,
                    color: AppColors.clay.withValues(alpha: 0.85),
                  ),
                ),
                Positioned(
                  bottom: 20,
                  left: 17,
                  child: _DecorationDot(
                    size: 7,
                    color: AppColors.leaf.withValues(alpha: 0.55),
                  ),
                ),
                Positioned(
                  top: 30,
                  left: 15,
                  child: Transform.rotate(
                    angle: -0.55,
                    child: Icon(
                      Icons.auto_awesome,
                      size: 15,
                      color: AppColors.clay.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 17,
                  right: 15,
                  child: Transform.rotate(
                    angle: 0.45,
                    child: Icon(
                      Icons.auto_awesome,
                      size: 12,
                      color: AppColors.leaf.withValues(alpha: 0.65),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Title.
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppType.fraunces(
              21,
              color: AppColors.ink,
            ).copyWith(
              height: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          // Description.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 290),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppType.inter(
                13,
                color: AppColors.mute,
                height: 1.6,
              ),
            ),
          ),

          if (showAction) ...[
            const SizedBox(height: 21),

            // Organic action button.
            PressScale(
              onTap: onAction!,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: 46,
                  minWidth: 112,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 21,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(17),
                    topRight: Radius.circular(13),
                    bottomRight: Radius.circular(19),
                    bottomLeft: Radius.circular(13),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.leaf,
                      AppColors.leafDark,
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.leafDark.withValues(alpha: 0.18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.leafDark.withValues(alpha: 0.20),
                      blurRadius: 13,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.20),
                      blurRadius: 2,
                      offset: const Offset(-1, -1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: AppType.inter(
                        13,
                        color: Colors.white,
                        weight: 600,
                      ),
                    ),
                    const SizedBox(width: 9),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DecorationDot extends StatelessWidget {
  const _DecorationDot({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 7,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

class _EmptyStateArtworkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    // Organic background shape.
    final organicPath = Path()
      ..moveTo(width * 0.50, height * 0.08)
      ..cubicTo(
        width * 0.77,
        height * 0.02,
        width * 0.94,
        height * 0.25,
        width * 0.91,
        height * 0.48,
      )
      ..cubicTo(
        width * 0.98,
        height * 0.72,
        width * 0.77,
        height * 0.91,
        width * 0.53,
        height * 0.91,
      )
      ..cubicTo(
        width * 0.29,
        height * 0.99,
        width * 0.10,
        height * 0.81,
        width * 0.12,
        height * 0.58,
      )
      ..cubicTo(
        width * 0.01,
        height * 0.35,
        width * 0.22,
        height * 0.13,
        width * 0.50,
        height * 0.08,
      )
      ..close();

    final shadowPaint = Paint()
      ..color = AppColors.leafDark.withValues(alpha: 0.10)
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        12,
      );

    canvas.drawPath(
      organicPath.shift(const Offset(0, 5)),
      shadowPaint,
    );

    final backgroundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.leafLight.withValues(alpha: 0.75),
          AppColors.cream.withValues(alpha: 0.35),
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, width, height),
      );

    canvas.drawPath(organicPath, backgroundPaint);

    // Fine organic outline.
    final outlinePaint = Paint()
      ..color = AppColors.leaf.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawPath(organicPath, outlinePaint);

    // Curved botanical line.
    final botanicalPath = Path()
      ..moveTo(width * 0.18, height * 0.70)
      ..cubicTo(
        width * 0.28,
        height * 0.57,
        width * 0.30,
        height * 0.39,
        width * 0.44,
        height * 0.25,
      );

    final botanicalPaint = Paint()
      ..color = AppColors.leaf.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(botanicalPath, botanicalPaint);

    // Small leaf silhouette.
    final leafPath = Path()
      ..moveTo(width * 0.30, height * 0.48)
      ..cubicTo(
        width * 0.17,
        height * 0.37,
        width * 0.20,
        height * 0.27,
        width * 0.35,
        height * 0.35,
      )
      ..cubicTo(
        width * 0.38,
        height * 0.42,
        width * 0.35,
        height * 0.47,
        width * 0.30,
        height * 0.48,
      )
      ..close();

    final leafPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.leaf.withValues(alpha: 0.45),
          AppColors.leafLight.withValues(alpha: 0.65),
        ],
      ).createShader(
        Rect.fromLTWH(
          width * 0.18,
          height * 0.25,
          width * 0.22,
          height * 0.25,
        ),
      );

    canvas.drawPath(leafPath, leafPaint);

    final leafVein = Path()
      ..moveTo(width * 0.22, height * 0.34)
      ..quadraticBezierTo(
        width * 0.28,
        height * 0.39,
        width * 0.34,
        height * 0.44,
      );

    canvas.drawPath(
      leafVein,
      botanicalPaint,
    );

    // Small highlight.
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65);

    canvas.drawCircle(
      Offset(width * 0.72, height * 0.20),
      2.5,
      highlightPaint,
    );

    canvas.drawCircle(
      Offset(width * 0.78, height * 0.25),
      1.3,
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _EmptyStateArtworkPainter oldDelegate) {
    return false;
  }
}
