import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/format.dart';
import 'core/haptics.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'core/widgets/app_icon_button.dart';
import 'core/widgets/press_scale.dart';
import 'data/settings.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/pump_history/pump_history_screen.dart';
import 'features/settings/settings_sheet.dart';
import 'features/statistics/statistics_screen.dart';
import 'features/vision/vision_screen.dart';
import 'state/greenhouse_state.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.settings,
    required this.state,
  });

  final SettingsController settings;
  final GreenhouseState state;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (!mounted || active == _appActive) return;

    setState(() {
      _appActive = active;
    });

    widget.state.setAppActive(active);
  }

  Future<void> _openSettings() async {
    await showSettingsSheet(context, widget.settings);
  }

  void _selectTab(int index) {
    if (index < 0 || index > 3 || _index == index) return;
    tapHaptic();
    setState(() {
      _index = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings.settings;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.card,
        systemNavigationBarDividerColor: AppColors.line,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.page,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _TopBar(
                state: widget.state,
                onOpenSettings: _openSettings,
              ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: [
                    DashboardScreen(
                      state: widget.state,
                      onOpenSettings: _openSettings,
                    ),
                    StatisticsScreen(
                      state: widget.state,
                      active: _index == 1 && _appActive,
                    ),
                    PumpHistoryScreen(
                      state: widget.state,
                    ),
                    VisionScreen(
                      settings: settings,
                      active: _index == 3 && _appActive,
                      onOpenSettings: _openSettings,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _BottomNavBar(
          index: _index,
          onChanged: _selectTab,
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.state,
    required this.onOpenSettings,
  });

  final GreenhouseState state;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final node = state.node;
        final stale = state.isStale;
        final latestTime = state.latest?.timestamp;

        final Color dotColor;
        final String statusLabel;

        if (node == null) {
          dotColor = AppColors.mute;
          statusLabel = 'Menunggu';
        } else if (!node.online) {
          dotColor = AppColors.danger;
          statusLabel = 'Offline';
        } else if (stale) {
          dotColor = AppColors.warningFill;
          statusLabel = 'Data basi';
        } else {
          dotColor = AppColors.leaf;
          statusLabel = latestTime != null
              ? 'Live ${Fmt.time(latestTime)}'
              : 'Live update';
        }

        return Container(
          decoration: const BoxDecoration(
            color: AppColors.card,
            border: Border(
              bottom: BorderSide(color: AppColors.line, width: 1),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              // Brand mark matching GH Monitor web sidebar logo.
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.leafLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.sage.withValues(alpha: 0.7),
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.eco_outlined,
                  size: 20,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'GH Monitor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.inter(
                        15,
                        weight: 700,
                        color: AppColors.ink,
                        height: 1.15,
                        letterSpacing: -0.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            state.isDemo
                                ? '$statusLabel · Demo'
                                : statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.inter(
                              11,
                              weight: 500,
                              color: AppColors.mute,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Muat ulang data',
                size: 40,
                iconSize: 19,
                loading: state.isManualRefreshing,
                onPressed: () => state.refresh(manual: true),
              ),
              const SizedBox(width: 8),
              AppIconButton(
                icon: Icons.settings_outlined,
                tooltip: 'Pengaturan',
                size: 40,
                iconSize: 19,
                filled: true,
                onPressed: onOpenSettings,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(
          top: BorderSide(color: AppColors.line, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _NavTab(
                label: 'Overview',
                icon: Icons.grid_view_outlined,
                activeIcon: Icons.grid_view_rounded,
                selected: index == 0,
                onTap: () => onChanged(0),
              ),
              _NavTab(
                label: 'Statistik',
                icon: Icons.bar_chart_outlined,
                activeIcon: Icons.bar_chart_rounded,
                selected: index == 1,
                onTap: () => onChanged(1),
              ),
              _NavTab(
                label: 'Pompa',
                icon: Icons.water_drop_outlined,
                activeIcon: Icons.water_drop_rounded,
                selected: index == 2,
                onTap: () => onChanged(2),
              ),
              _NavTab(
                label: 'Webcam',
                icon: Icons.photo_camera_outlined,
                activeIcon: Icons.photo_camera_rounded,
                selected: index == 3,
                onTap: () => onChanged(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? const Duration(milliseconds: 1)
        : const Duration(milliseconds: 160);

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: PressScale(
          onTap: onTap,
          haptic: false,
          scale: 0.96,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.leafLight : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Icon(
                  selected ? activeIcon : icon,
                  size: 20,
                  color: selected ? AppColors.forest : AppColors.mute,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  11,
                  weight: selected ? 650 : 500,
                  color: selected ? AppColors.forest : AppColors.mute,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
