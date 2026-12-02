
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/haptics.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_typography.dart';
import 'core/widgets/app_icon_button.dart';
import 'core/widgets/press_scale.dart';
import 'data/settings.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/settings/settings_sheet.dart';
import 'features/statistics/statistics_screen.dart';
import 'features/pump_history/pump_history_screen.dart';
import 'features/vision/vision_screen.dart';
import 'state/greenhouse_state.dart';

// ============================================================
// APP SHELL
// ============================================================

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

// ============================================================
// APP SHELL STATE
// ============================================================

class _AppShellState extends State<AppShell>
    with WidgetsBindingObserver {
  // 0 = Dashboard
  // 1 = Statistik
  // 2 = Riwayat Pompa
  // 3 = Vision Hub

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

  // ==========================================================
  // SETTINGS LISTENER
  // ==========================================================

  void _onSettingsChanged() {
    if (!mounted) return;

    setState(() {});
  }

  // ==========================================================
  // APPLICATION LIFECYCLE
  // ==========================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;

    if (!mounted || active == _appActive) return;

    setState(() {
      _appActive = active;
    });

    widget.state.setAppActive(active);
  }

  // ==========================================================
  // OPEN SETTINGS
  // ==========================================================

  Future<void> _openSettings() async {
    await showSettingsSheet(
      context,
      widget.settings,
    );
  }

  // ==========================================================
  // NAVIGATION
  // ==========================================================

  void _selectTab(int index) {
    if (index < 0 || index > 3 || _index == index) return;

    tapHaptic();

    setState(() {
      _index = index;
    });
  }

  // ==========================================================
  // BUILD
  // ==========================================================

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
              // Application header.
              _AppHeader(
                state: widget.state,
                onOpenSettings: _openSettings,
              ),

              // Keep page state alive when changing tabs.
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

        // Shared floating bottom navigation.
        bottomNavigationBar: _BottomNav(
          index: _index,
          onChanged: _selectTab,
        ),
      ),
    );
  }
}

// ============================================================
// APP HEADER
// ============================================================

class _AppHeader extends StatelessWidget {
  const _AppHeader({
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

        // ----------------------------------------------------
        // CONNECTION STATUS COLOR
        // ----------------------------------------------------

        final Color statusColor;

        if (node == null) {
          statusColor = AppColors.mute;
        } else if (!node.online) {
          statusColor = AppColors.danger;
        } else if (stale) {
          statusColor = AppColors.warningFill;
        } else {
          statusColor = AppColors.leaf;
        }

        // ----------------------------------------------------
        // CONNECTION STATUS TEXT
        // ----------------------------------------------------

        final nodePart = node == null
            ? 'Menunggu node'
            : '${node.id} · ${node.online ? 'Online' : 'Offline'}';

        final sourcePart = state.isDemo
            ? 'Data demo'
            : 'REST API';

        final statusText = [
          nodePart,
          if (stale) 'Data basi',
          sourcePart,
        ].join(' · ');

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            9,
            12,
            10,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              14,
              12,
              8,
              12,
            ),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(23),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(22),
                bottomLeft: Radius.circular(16),
              ),
              border: Border.all(
                color: AppColors.line.withValues(alpha: 0.75),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.leafDark.withValues(alpha: 0.045),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.75),
                  blurRadius: 3,
                  offset: const Offset(-1, -1),
                ),
              ],
            ),
            child: Row(
              children: [
                // --------------------------------------------
                // BRAND AND STATUS
                // --------------------------------------------

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          // Botanical brand mark.
                          Transform.rotate(
                            angle: -0.45,
                            child: Container(
                              width: 9,
                              height: 17,
                              decoration: BoxDecoration(
                                color: AppColors.leaf,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(10),
                                  topRight: Radius.circular(2),
                                  bottomRight: Radius.circular(10),
                                  bottomLeft: Radius.circular(2),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'I-WILL ',
                                    style: AppType.fraunces(
                                      19,
                                      weight: 650,
                                      color: AppColors.ink,
                                    ).copyWith(
                                      letterSpacing: -0.35,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Greenhouse',
                                    style: AppType.fraunces(
                                      19,
                                      weight: 450,
                                      color: AppColors.leafDark,
                                    ).copyWith(
                                      letterSpacing: -0.45,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      // Connection indicator.
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: statusColor.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 5,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 7),

                          Expanded(
                            child: Text(
                              statusText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.inter(
                                10,
                                weight: 550,
                                color: AppColors.mute,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 7),

                // --------------------------------------------
                // ESP-NOW NODE SELECTOR
                // --------------------------------------------

                PopupMenuButton<String>(
                  tooltip: 'Pilih Node ESP-NOW',
                  padding: EdgeInsets.zero,
                  elevation: 10,
                  color: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                  onSelected: (nodeId) {
                    state.switchNode(nodeId);
                  },
                  itemBuilder: (context) => [
                    for (final id in const [
                      'ESP_01',
                      'ESP_02',
                      'ESP_03',
                      'ESP_04',
                    ])
                      PopupMenuItem<String>(
                        value: id,
                        child: Row(
                          children: [
                            Icon(
                              Icons.memory_rounded,
                              size: 17,
                              color: state.selectedNodeId == id
                                  ? AppColors.leaf
                                  : AppColors.mute,
                            ),

                            const SizedBox(width: 10),

                            Expanded(
                              child: Text(
                                id,
                                style: AppType.inter(
                                  12.5,
                                  weight: state.selectedNodeId == id
                                      ? 700
                                      : 500,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),

                            if (state.selectedNodeId == id)
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: AppColors.leaf,
                              ),
                          ],
                        ),
                      ),
                  ],
                  child: Container(
                    width: 41,
                    height: 43,
                    decoration: BoxDecoration(
                      color: AppColors.leafLight.withValues(
                        alpha: 0.72,
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(15),
                        topRight: Radius.circular(11),
                        bottomRight: Radius.circular(16),
                        bottomLeft: Radius.circular(11),
                      ),
                      border: Border.all(
                        color: AppColors.leaf.withValues(alpha: 0.12),
                      ),
                    ),
                    child: const Icon(
                      Icons.hub_rounded,
                      size: 20,
                      color: AppColors.leafDark,
                    ),
                  ),
                ),

                const SizedBox(width: 4),

                // --------------------------------------------
                // MANUAL REFRESH
                // --------------------------------------------

                AppIconButton(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Muat ulang data',
                  loading: state.isManualRefreshing,
                  onPressed: () {
                    state.refresh(manual: true);
                  },
                ),

                const SizedBox(width: 3),

                // --------------------------------------------
                // SETTINGS
                // --------------------------------------------

                AppIconButton(
                  icon: Icons.tune_rounded,
                  tooltip: 'Pengaturan',
                  filled: true,
                  onPressed: onOpenSettings,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// BOTTOM NAVIGATION
// ============================================================

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        14,
        0,
        14,
        8,
      ),
      child: Container(
        height: 69,
        padding: const EdgeInsets.symmetric(
          horizontal: 7,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(19),
            bottomRight: Radius.circular(22),
            bottomLeft: Radius.circular(19),
          ),
          border: Border.all(
            color: AppColors.line.withValues(alpha: 0.82),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.leafDark.withValues(alpha: 0.09),
              blurRadius: 22,
              offset: const Offset(0, 7),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.75),
              blurRadius: 3,
              offset: const Offset(-1, -1),
            ),
          ],
        ),
        child: Row(
          children: [
            _NavItem(
              label: 'Dashboard',
              icon: Icons.dashboard_outlined,
              activeIcon: Icons.dashboard_rounded,
              selected: index == 0,
              onTap: () => onChanged(0),
            ),

            _NavItem(
              label: 'Statistik',
              icon: Icons.insights_outlined,
              activeIcon: Icons.insights_rounded,
              selected: index == 1,
              onTap: () => onChanged(1),
            ),

            _NavItem(
              label: 'Pompa',
              icon: Icons.history_outlined,
              activeIcon: Icons.history_rounded,
              selected: index == 2,
              onTap: () => onChanged(2),
            ),

            _NavItem(
              label: 'Vision Hub',
              icon: Icons.videocam_outlined,
              activeIcon: Icons.videocam_rounded,
              selected: index == 3,
              onTap: () => onChanged(3),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// NAVIGATION ITEM
// ============================================================

class _NavItem extends StatelessWidget {
  const _NavItem({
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
        : const Duration(milliseconds: 180);

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: PressScale(
          onTap: onTap,
          haptic: false,
          scale: 0.97,
          child: SizedBox(
            height: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // --------------------------------------------
                // ACTIVE ICON SURFACE
                // --------------------------------------------

                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: 43,
                  height: 31,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.leafLight
                        : Colors.transparent,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(13),
                      topRight: Radius.circular(10),
                      bottomRight: Radius.circular(14),
                      bottomLeft: Radius.circular(10),
                    ),
                    border: selected
                        ? Border.all(
                      color: AppColors.leaf.withValues(
                        alpha: 0.10,
                      ),
                    )
                        : null,
                    boxShadow: selected
                        ? [
                      BoxShadow(
                        color: AppColors.leaf.withValues(
                          alpha: 0.08,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: animation,
                          child: child,
                        ),
                      );
                    },
                    child: Icon(
                      selected ? activeIcon : icon,
                      key: ValueKey(selected),
                      size: 19,
                      color: selected
                          ? AppColors.leafDark
                          : AppColors.mute,
                    ),
                  ),
                ),

                const SizedBox(height: 4),

                // --------------------------------------------
                // NAVIGATION LABEL
                // --------------------------------------------

                AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  style: AppType.inter(
                    10,
                    weight: selected ? 700 : 500,
                    color: selected
                        ? AppColors.leafDark
                        : AppColors.mute,
                    height: 1.15,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
