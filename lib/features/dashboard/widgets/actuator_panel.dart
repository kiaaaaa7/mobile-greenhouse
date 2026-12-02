import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_button.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../data/models.dart';
import '../../../state/greenhouse_state.dart';

class ActuatorPanel extends StatefulWidget {
  const ActuatorPanel({super.key, required this.state, required this.demo});

  final GreenhouseState state;
  final bool demo;

  @override
  State<ActuatorPanel> createState() => _ActuatorPanelState();
}

class _ActuatorPanelState extends State<ActuatorPanel> {
  final Set<ActuatorId> _pending = {};

  Future<void> _toggle(ActuatorId id) async {
    if (_pending.contains(id)) return;
    final next = !widget.state.actuators.valueOf(id);
    setState(() => _pending.add(id));
    try {
      await widget.state.setActuator(id, next);
    } on ActuatorFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _pending.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final actuators = widget.state.actuators;
    return Column(
      children: [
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
        const SizedBox(height: 10),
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
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              widget.demo ? Icons.science_outlined : Icons.cloud_done_outlined,
              size: 14,
              color: AppColors.mute,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                widget.demo
                    ? 'Mode demo: sakelar hanya mengubah tampilan, tidak ada perintah yang dikirim ke perangkat.'
                    : 'Perintah dikirim ke node melalui REST API. Status akhir mengikuti respons server.',
                style: AppType.inter(10.5, color: AppColors.mute, height: 1.45),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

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
    final (icon, color, background) = switch (id) {
      ActuatorId.fan => (Icons.air_rounded, AppColors.info, AppColors.infoSoft),
      ActuatorId.light => (
        Icons.lightbulb_outline_rounded,
        AppColors.clay,
        AppColors.warningSoft,
      ),
      ActuatorId.waterPump => (
        Icons.waves_rounded,
        AppColors.info,
        AppColors.infoSoft,
      ),
      ActuatorId.nutrientPump => (
        Icons.science_outlined,
        AppColors.leafDark,
        AppColors.leafLight,
      ),
    };

    return Semantics(
      button: true,
      toggled: on,
      label:
          '${id.label}, ${on ? 'menyala' : 'mati'}. Ketuk untuk ${on ? 'mematikan' : 'menyalakan'}.',
      excludeSemantics: true,
      child: PressScale(
        onTap: pending ? null : onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 120),
          opacity: pending ? 0.6 : 1,
          child: Container(
            height: 112,
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: on
                    ? color.withValues(alpha: 0.26)
                    : AppColors.line.withValues(alpha: 0.72),
              ),
              boxShadow: const [AppColors.cardShadow],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppIconTile(
                      icon: icon,
                      size: 28,
                      color: color,
                      background: background,
                    ),
                    const Spacer(),
                    _MiniSwitch(on: on),
                  ],
                ),
                const Spacer(),
                Text(
                  id.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    12.5,
                    weight: 600,
                    color: AppColors.ink,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  style: AppType.inter(
                    10.5,
                    weight: 550,
                    color: on ? color : AppColors.mute,
                    height: 1.2,
                  ),
                  child: Text(on ? 'Menyala' : 'Mati'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniSwitch extends StatelessWidget {
  const _MiniSwitch({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 1)
        : const Duration(milliseconds: 160);
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      width: 40,
      height: 24,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: on ? AppColors.leaf : AppColors.line,
        borderRadius: BorderRadius.circular(12),
      ),
      child: AnimatedAlign(
        duration: duration,
        curve: Curves.easeOut,
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.18),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
