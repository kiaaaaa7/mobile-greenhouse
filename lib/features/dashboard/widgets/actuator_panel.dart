
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../data/models.dart';
import '../../../state/greenhouse_state.dart';

// ============================================================
// ACTUATOR PANEL
// ============================================================

class ActuatorPanel extends StatefulWidget {
  const ActuatorPanel({
    super.key,
    required this.state,
    required this.demo,
  });

  final GreenhouseState state;
  final bool demo;

  @override
  State<ActuatorPanel> createState() => _ActuatorPanelState();
}

class _ActuatorPanelState extends State<ActuatorPanel> {
  final Set<ActuatorId> _pending = {};

  // ==========================================================
  // TOGGLE ACTUATOR
  // ==========================================================

  Future<void> _toggle(ActuatorId id) async {
    if (_pending.contains(id)) return;

    final next = !widget.state.actuators.valueOf(id);

    setState(() {
      _pending.add(id);
    });

    try {
      await widget.state.setActuator(id, next);
    } on ActuatorFailure catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.forestDeep,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
    } finally {
      if (mounted) {
        setState(() {
          _pending.remove(id);
        });
      }
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final actuators = widget.state.actuators;

    return Column(
      children: [
        // ----------------------------------------------------
        // ROW 1: FAN AND LIGHT
        // ----------------------------------------------------

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ActuatorTile(
                id: ActuatorId.fan,
                on: actuators.fan,
                pending: _pending.contains(ActuatorId.fan),
                onTap: () => _toggle(ActuatorId.fan),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActuatorTile(
                id: ActuatorId.light,
                on: actuators.light,
                pending: _pending.contains(ActuatorId.light),
                onTap: () => _toggle(ActuatorId.light),
              ),
            ),
          ],
        ),

        const SizedBox(height: 11),

        // ----------------------------------------------------
        // ROW 2: WATER PUMP AND NUTRIENT PUMP
        // ----------------------------------------------------

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ActuatorTile(
                id: ActuatorId.waterPump,
                on: actuators.waterPump,
                pending: _pending.contains(ActuatorId.waterPump),
                onTap: () => _toggle(ActuatorId.waterPump),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActuatorTile(
                id: ActuatorId.nutrientPump,
                on: actuators.nutrientPump,
                pending: _pending.contains(ActuatorId.nutrientPump),
                onTap: () => _toggle(ActuatorId.nutrientPump),
              ),
            ),
          ],
        ),

        const SizedBox(height: 13),

        // ----------------------------------------------------
        // CONTROL INFORMATION
        // ----------------------------------------------------

        _ActuatorModeNotice(
          demo: widget.demo,
        ),
      ],
    );
  }
}

// ============================================================
// ACTUATOR TILE
// ============================================================

class _ActuatorTile extends StatelessWidget {
  const _ActuatorTile({
    required this.id,
    required this.on,
    required this.pending,
    required this.onTap,
  });

  final ActuatorId id;
  final bool on;
  final bool pending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color, iconBackground, description) = switch (id) {
      ActuatorId.fan => (
      Icons.air_rounded,
      AppColors.info,
      AppColors.infoSoft,
      'Sirkulasi udara',
      ),
      ActuatorId.light => (
      Icons.lightbulb_outline_rounded,
      AppColors.clay,
      AppColors.warningSoft,
      'Penerangan greenhouse',
      ),
      ActuatorId.waterPump => (
      Icons.waves_rounded,
      AppColors.info,
      AppColors.infoSoft,
      'Sirkulasi air',
      ),
      ActuatorId.nutrientPump => (
      Icons.science_outlined,
      AppColors.leafDark,
      AppColors.leafLight,
      'Distribusi nutrisi',
      ),
    };

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final duration = reduceMotion
        ? const Duration(milliseconds: 1)
        : const Duration(milliseconds: 180);

    final background = on
        ? Color.alphaBlend(
      color.withValues(alpha: 0.075),
      AppColors.card,
    )
        : AppColors.card;

    return Semantics(
      button: true,
      toggled: on,
      label:
      '${id.label}, ${on ? 'menyala' : 'mati'}. '
          '${pending ? 'Perintah sedang diproses.' : 'Ketuk untuk ${on ? 'mematikan' : 'menyalakan'}.'}',
      excludeSemantics: true,
      child: PressScale(
        onTap: pending ? null : onTap,
        scale: 0.975,
        child: AnimatedOpacity(
          duration: duration,
          opacity: pending ? 0.72 : 1,
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            height: 124,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
            decoration: BoxDecoration(
              color: background,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(23),
                topRight: Radius.circular(15),
                bottomRight: Radius.circular(22),
                bottomLeft: Radius.circular(16),
              ),
              border: Border.all(
                color: on
                    ? color.withValues(alpha: 0.30)
                    : AppColors.line.withValues(alpha: 0.82),
                width: on ? 1.3 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(
                    alpha: on ? 0.09 : 0.035,
                  ),
                  blurRadius: on ? 16 : 11,
                  offset: const Offset(0, 5),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.70),
                  blurRadius: 3,
                  offset: const Offset(-1, -1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(21),
                bottomLeft: Radius.circular(15),
              ),
              child: Stack(
                children: [
                  // ------------------------------------------
                  // ABSTRACT BACKGROUND
                  // ------------------------------------------

                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _ActuatorDecorationPainter(
                          color: color,
                          active: on,
                        ),
                      ),
                    ),
                  ),

                  // ------------------------------------------
                  // TILE CONTENT
                  // ------------------------------------------

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Icon tile.
                          AnimatedContainer(
                            duration: duration,
                            width: 37,
                            height: 37,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  iconBackground,
                                  Color.lerp(
                                    iconBackground,
                                    Colors.white,
                                    0.32,
                                  )!,
                                ],
                              ),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(14),
                                topRight: Radius.circular(10),
                                bottomRight: Radius.circular(15),
                                bottomLeft: Radius.circular(10),
                              ),
                              border: Border.all(
                                color: color.withValues(alpha: 0.12),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.08),
                                  blurRadius: 7,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              icon,
                              size: 20,
                              color: color,
                            ),
                          ),

                          const Spacer(),

                          _MiniSwitch(
                            on: on,
                            pending: pending,
                            color: color,
                          ),
                        ],
                      ),

                      const Spacer(),

                      // Actuator name.
                      Text(
                        id.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.inter(
                          12,
                          weight: 700,
                          color: AppColors.ink,
                          height: 1.2,
                        ),
                      ),

                      const SizedBox(height: 3),

                      // Actuator description.
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.inter(
                          9,
                          color: AppColors.mute,
                          height: 1.2,
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Active or inactive status.
                      AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: Curves.easeOut,
                        style: AppType.inter(
                          10,
                          weight: 700,
                          color: pending
                              ? AppColors.warning
                              : on
                              ? color
                              : AppColors.mute,
                          height: 1.2,
                        ),
                        child: Text(
                          pending
                              ? 'Memproses perintah...'
                              : on
                              ? 'Menyala'
                              : 'Mati',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MINI SWITCH
// ============================================================

class _MiniSwitch extends StatelessWidget {
  const _MiniSwitch({
    required this.on,
    required this.pending,
    required this.color,
  });

  final bool on;
  final bool pending;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final duration = reduceMotion
        ? const Duration(milliseconds: 1)
        : const Duration(milliseconds: 180);

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: 43,
      height: 26,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: on
              ? [
            color,
            Color.lerp(color, AppColors.forestDeep, 0.18)!,
          ]
              : [
            AppColors.line,
            AppColors.skeleton,
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(11),
          bottomRight: Radius.circular(14),
          bottomLeft: Radius.circular(11),
        ),
        boxShadow: [
          if (on)
            BoxShadow(
              color: color.withValues(alpha: 0.19),
              blurRadius: 7,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: duration,
            curve: Curves.easeOutCubic,
            alignment: on
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.17),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),

          if (pending)
            Positioned.fill(
              child: Center(
                child: SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      on ? Colors.white : AppColors.leafDark,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// ACTUATOR MODE NOTICE
// ============================================================

class _ActuatorModeNotice extends StatelessWidget {
  const _ActuatorModeNotice({
    required this.demo,
  });

  final bool demo;

  @override
  Widget build(BuildContext context) {
    final color = demo ? AppColors.clay : AppColors.leafDark;

    final background = demo
        ? AppColors.warningSoft.withValues(alpha: 0.58)
        : AppColors.leafLight.withValues(alpha: 0.58);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 11, 13, 11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(11),
          bottomRight: Radius.circular(16),
          bottomLeft: Radius.circular(11),
        ),
        border: Border.all(
          color: color.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.60),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(
              demo
                  ? Icons.science_outlined
                  : Icons.cloud_done_outlined,
              size: 16,
              color: color,
            ),
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              demo
                  ? 'Mode demo: sakelar hanya mengubah tampilan, '
                  'tidak ada perintah yang dikirim ke perangkat.'
                  : 'Perintah dikirim ke node melalui REST API. '
                  'Status akhir mengikuti respons server.',
              style: AppType.inter(
                10,
                color: AppColors.mute,
                height: 1.5,
                weight: 500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ACTUATOR DECORATION PAINTER
// ============================================================

class _ActuatorDecorationPainter extends CustomPainter {
  const _ActuatorDecorationPainter({
    required this.color,
    required this.active,
  });

  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    final opacity = active ? 0.12 : 0.055;

    final organicPath = Path()
      ..moveTo(width * 0.76, -height * 0.08)
      ..cubicTo(
        width * 0.92,
        -height * 0.14,
        width * 1.08,
        height * 0.03,
        width * 1.02,
        height * 0.30,
      )
      ..cubicTo(
        width * 0.98,
        height * 0.49,
        width * 0.84,
        height * 0.54,
        width * 0.72,
        height * 0.41,
      )
      ..cubicTo(
        width * 0.61,
        height * 0.27,
        width * 0.64,
        height * 0.04,
        width * 0.76,
        -height * 0.08,
      )
      ..close();

    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color.withValues(alpha: opacity),
          color.withValues(alpha: opacity * 0.25),
        ],
      ).createShader(
        Rect.fromLTWH(
          width * 0.60,
          0,
          width * 0.45,
          height * 0.55,
        ),
      );

    canvas.drawPath(organicPath, fill);

    // Decorative curved line.
    final curve = Path()
      ..moveTo(width * 0.82, height * 0.05)
      ..cubicTo(
        width * 0.85,
        height * 0.17,
        width * 0.91,
        height * 0.25,
        width * 0.99,
        height * 0.32,
      );

    final stroke = Paint()
      ..color = color.withValues(alpha: opacity + 0.035)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(curve, stroke);

    // Small highlight.
    canvas.drawCircle(
      Offset(width * 0.93, height * 0.13),
      2,
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant _ActuatorDecorationPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.active != active;
  }
}
