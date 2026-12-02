
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Animated floating particles for the GREENTEA interface.
///
/// Features:
/// - Soft floating circles
/// - Small botanical leaf particles
/// - Subtle sparkle particles
/// - Custom particle colors and sizes
/// - Adjustable animation speed and opacity
/// - Deterministic particle positions using a seed
/// - No external image assets required
class FloatingParticles extends StatefulWidget {
  const FloatingParticles({
    super.key,
    required this.child,
    this.particleCount = 20,
    this.colors,
    this.minParticleSize = 2,
    this.maxParticleSize = 6,
    this.opacity = 0.24,
    this.speed = 1,
    this.horizontalDrift = 16,
    this.seed = 7,
    this.enabled = true,
    this.clipBehavior = Clip.hardEdge,
  })  : assert(particleCount >= 0),
        assert(minParticleSize > 0),
        assert(maxParticleSize >= minParticleSize),
        assert(opacity >= 0 && opacity <= 1),
        assert(speed > 0),
        assert(horizontalDrift >= 0);

  /// Content displayed above the particles.
  final Widget child;

  /// Number of particles.
  final int particleCount;

  /// Custom particle color palette.
  ///
  /// When null, GREENTEA theme colors are used.
  final List<Color>? colors;

  /// Minimum particle radius.
  final double minParticleSize;

  /// Maximum particle radius.
  final double maxParticleSize;

  /// Overall particle opacity.
  final double opacity;

  /// Animation speed multiplier.
  ///
  /// Higher values make particles move faster.
  final double speed;

  /// Horizontal movement intensity in logical pixels.
  final double horizontalDrift;

  /// Random seed for consistent particle distribution.
  final int seed;

  /// Enables or disables particle animation.
  final bool enabled;

  /// Clipping behavior of the particle layer.
  final Clip clipBehavior;

  @override
  State<FloatingParticles> createState() => _FloatingParticlesState();
}

class _FloatingParticlesState extends State<FloatingParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late List<_FloatingParticle> _particles;

  Duration get _animationDuration {
    final milliseconds = math.max(
      1,
      (24000 / widget.speed).round(),
    );

    return Duration(milliseconds: milliseconds);
  }

  List<Color> get _palette {
    return widget.colors ??
        [
          AppColors.leaf,
          AppColors.sage,
          AppColors.lime,
          AppColors.leafLight,
          AppColors.moss,
        ];
  }

  @override
  void initState() {
    super.initState();

    _particles = _createParticles();

    _controller = AnimationController(
      vsync: this,
      duration: _animationDuration,
    );

    if (widget.enabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant FloatingParticles oldWidget) {
    super.didUpdateWidget(oldWidget);

    final particlesChanged =
        oldWidget.particleCount != widget.particleCount ||
            oldWidget.seed != widget.seed ||
            oldWidget.minParticleSize != widget.minParticleSize ||
            oldWidget.maxParticleSize != widget.maxParticleSize ||
            !listEquals(oldWidget.colors, widget.colors);

    if (particlesChanged) {
      _particles = _createParticles();
    }

    if (oldWidget.speed != widget.speed) {
      _controller.duration = _animationDuration;
    }

    if (oldWidget.enabled != widget.enabled) {
      if (widget.enabled) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  List<_FloatingParticle> _createParticles() {
    final random = math.Random(widget.seed);
    final palette = _palette;

    if (palette.isEmpty || widget.particleCount == 0) {
      return const [];
    }

    return List.generate(widget.particleCount, (index) {
      final sizeRange =
          widget.maxParticleSize - widget.minParticleSize;

      final size = widget.minParticleSize +
          random.nextDouble() * sizeRange;

      return _FloatingParticle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: size,
        phase: random.nextDouble() * math.pi * 2,
        speed: 0.16 + random.nextDouble() * 0.24,
        sway: 0.45 + random.nextDouble() * 0.55,
        opacityFactor: 0.4 + random.nextDouble() * 0.6,
        rotation: random.nextDouble() * math.pi * 2,
        color: palette[random.nextInt(palette.length)],
        shape: index % 7 == 0
            ? _ParticleShape.leaf
            : index % 5 == 0
            ? _ParticleShape.sparkle
            : _ParticleShape.circle,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: widget.clipBehavior,
      children: [
        if (widget.enabled && _particles.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _FloatingParticlesPainter(
                        particles: _particles,
                        progress: _controller.value,
                        opacity: widget.opacity,
                        horizontalDrift: widget.horizontalDrift,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        widget.child,
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

/// Internal particle information.
class _FloatingParticle {
  const _FloatingParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.phase,
    required this.speed,
    required this.sway,
    required this.opacityFactor,
    required this.rotation,
    required this.color,
    required this.shape,
  });

  final double x;
  final double y;
  final double size;
  final double phase;
  final double speed;
  final double sway;
  final double opacityFactor;
  final double rotation;
  final Color color;
  final _ParticleShape shape;
}

enum _ParticleShape {
  circle,
  leaf,
  sparkle,
}

/// Paints and animates all floating particles.
class _FloatingParticlesPainter extends CustomPainter {
  const _FloatingParticlesPainter({
    required this.particles,
    required this.progress,
    required this.opacity,
    required this.horizontalDrift,
  });

  final List<_FloatingParticle> particles;
  final double progress;
  final double opacity;
  final double horizontalDrift;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || particles.isEmpty || opacity <= 0) {
      return;
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    for (final particle in particles) {
      _paintParticle(
        canvas: canvas,
        size: size,
        particle: particle,
      );
    }

    canvas.restore();
  }

  void _paintParticle({
    required Canvas canvas,
    required Size size,
    required _FloatingParticle particle,
  }) {
    final travel = progress * particle.speed;

    final verticalPosition =
        (particle.y - travel) % 1.0;

    final horizontalWave = math.sin(
      progress * math.pi * 2 * particle.speed +
          particle.phase,
    );

    final secondaryWave = math.cos(
      progress * math.pi * 2 * 0.35 +
          particle.phase,
    );

    final x = particle.x * size.width +
        horizontalWave *
            horizontalDrift *
            particle.sway +
        secondaryWave * horizontalDrift * 0.12;

    final y = verticalPosition * size.height;

    final center = Offset(x, y);

    final particleOpacity =
        opacity * particle.opacityFactor;

    switch (particle.shape) {
      case _ParticleShape.circle:
        _paintCircle(
          canvas,
          center,
          particle,
          particleOpacity,
        );

      case _ParticleShape.leaf:
        _paintLeaf(
          canvas,
          center,
          particle,
          particleOpacity,
          progress,
        );

      case _ParticleShape.sparkle:
        _paintSparkle(
          canvas,
          center,
          particle,
          particleOpacity,
        );
    }
  }

  void _paintCircle(
      Canvas canvas,
      Offset center,
      _FloatingParticle particle,
      double alpha,
      ) {
    final glowPaint = Paint()
      ..color = particle.color.withValues(
        alpha: alpha * 0.22,
      )
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        particle.size * 1.2,
      );

    canvas.drawCircle(
      center,
      particle.size * 1.7,
      glowPaint,
    );

    final bodyPaint = Paint()
      ..color = particle.color.withValues(
        alpha: alpha * 0.75,
      );

    canvas.drawCircle(
      center,
      particle.size * 0.65,
      bodyPaint,
    );

    final highlightPaint = Paint()
      ..color = Colors.white.withValues(
        alpha: alpha * 0.8,
      );

    canvas.drawCircle(
      center.translate(
        -particle.size * 0.18,
        -particle.size * 0.18,
      ),
      particle.size * 0.2,
      highlightPaint,
    );
  }

  void _paintLeaf(
      Canvas canvas,
      Offset center,
      _FloatingParticle particle,
      double alpha,
      double progress,
      ) {
    final rotation = particle.rotation +
        math.sin(progress * math.pi * 2 + particle.phase) *
            0.16;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final length = particle.size * 2.5;
    final width = particle.size * 0.9;

    final leafPath = Path()
      ..moveTo(-length / 2, 0)
      ..quadraticBezierTo(
        0,
        -width * 1.1,
        length / 2,
        0,
      )
      ..quadraticBezierTo(
        0,
        width * 1.1,
        -length / 2,
        0,
      )
      ..close();

    final leafPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          particle.color.withValues(alpha: alpha * 0.45),
          particle.color.withValues(alpha: alpha),
          particle.color.withValues(alpha: alpha * 0.55),
        ],
      ).createShader(
        Rect.fromCenter(
          center: Offset.zero,
          width: length,
          height: width * 2,
        ),
      );

    canvas.drawPath(leafPath, leafPaint);

    final veinPaint = Paint()
      ..color = Colors.white.withValues(
        alpha: alpha * 0.55,
      )
      ..strokeWidth = 0.55
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(-length * 0.35, 0),
      Offset(length * 0.35, 0),
      veinPaint,
    );

    canvas.restore();
  }

  void _paintSparkle(
      Canvas canvas,
      Offset center,
      _FloatingParticle particle,
      double alpha,
      ) {
    final radius = particle.size * 1.5;

    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx,
        center.dy,
        center.dx + radius * 0.45,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx,
        center.dy,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx,
        center.dy,
        center.dx - radius * 0.45,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx,
        center.dy,
        center.dx,
        center.dy - radius,
      )
      ..close();

    final sparklePaint = Paint()
      ..color = particle.color.withValues(
        alpha: alpha * 0.8,
      );

    canvas.drawPath(path, sparklePaint);
  }

  @override
  bool shouldRepaint(
      covariant _FloatingParticlesPainter oldDelegate,
      ) {
    return oldDelegate.progress != progress ||
        oldDelegate.opacity != opacity ||
        oldDelegate.horizontalDrift != horizontalDrift ||
        !identical(oldDelegate.particles, particles);
  }
}
