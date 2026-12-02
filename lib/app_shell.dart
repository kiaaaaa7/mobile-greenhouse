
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
  // ----------------------------------------------------------
  // NAVIGATION INDEX
  // ----------------------------------------------------------
  //
  // 0 = Dashboard
  // 1 = Statistik
  // 2 = Riwayat Pompa
  // 3 = Vision Hub

  int _index = 0;

  bool _appActive = true;

  // ==========================================================
  // INIT STATE
  // ==========================================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    widget.settings.addListener(_onSettingsChanged);
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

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
    if (mounted) {
      setState(() {});
    }
  }

  // ==========================================================
  // APPLICATION LIFECYCLE
  // ==========================================================

  @override
  void didChangeAppLifecycleState(
      AppLifecycleState state,
      ) {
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
  // CHANGE NAVIGATION TAB
  // ==========================================================

  void _selectTab(int index) {
    if (_index == index) return;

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

        // ----------------------------------------------------
        // MAIN BODY
        // ----------------------------------------------------

        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ------------------------------------------------
              // APP HEADER
              // ------------------------------------------------

              _AppHeader(
                state: widget.state,
                onOpenSettings: _openSettings,
              ),

              // ------------------------------------------------
              // PAGE CONTENT
              // ------------------------------------------------

              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: [
                    // ==========================================
                    // 0. DASHBOARD
                    // ==========================================

                    DashboardScreen(
                      state: widget.state,
                      onOpenSettings: _openSettings,
                    ),

                    // ==========================================
                    // 1. STATISTICS
                    // ==========================================

                    StatisticsScreen(
                      state: widget.state,
                      active: _index == 1 && _appActive,
                    ),

                    // ==========================================
                    // 2. PUMP HISTORY
                    // ==========================================

                    PumpHistoryScreen(
                      state: widget.state,
                    ),

                    // ==========================================
                    // 3. VISION HUB
                    // ==========================================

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

        // ----------------------------------------------------
        // BOTTOM NAVIGATION
        // ----------------------------------------------------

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

  // ==========================================================
  // BUILD HEADER
  // ==========================================================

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

        final dotColor = node == null
            ? AppColors.mute
            : !node.online
            ? AppColors.danger
            : stale
            ? AppColors.warningFill
            : AppColors.leaf;

        // ----------------------------------------------------
        // CONNECTION STATUS TEXT
        // ----------------------------------------------------

        final nodePart = node == null
            ? 'Menunggu node'
            : '${node.id} · ${node.online ? 'Online' : 'Offline'}';

        final stalePart = stale ? 'Data basi' : null;

        final sourcePart = state.isDemo
            ? 'Data demo'
            : 'REST API';

        final statusText = [
          nodePart,
          ?stalePart,
          sourcePart,
        ].join(' · ');

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            8,
            8,
            8,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ----------------------------------------------
              // APP BRAND
              // ----------------------------------------------

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'I-WILL ',
                            style: AppType.fraunces(
                              21,
                              weight: 620,
                              color: AppColors.ink,
                            ).copyWith(
                              letterSpacing: -0.25,
                            ),
                          ),
                          TextSpan(
                            text: 'Greenhouse',
                            style: AppType.fraunces(
                              21,
                              weight: 430,
                              color: AppColors.leafDark,
                            ).copyWith(
                              letterSpacing: -0.25,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const SizedBox(height: 3),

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

                        Expanded(
                          child: Text(
                            statusText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.inter(
                              10.5,
                              weight: 550,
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

              const SizedBox(width: 6),

              // ----------------------------------------------
              // ESP-NOW NODE SELECTOR
              // ----------------------------------------------

              PopupMenuButton<String>(
                tooltip: 'Pilih Node ESP-NOW',
                icon: const Icon(
                  Icons.hub_rounded,
                  size: 20,
                  color: AppColors.leafDark,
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
                    PopupMenuItem(
                      value: id,
                      child: Row(
                        children: [
                          Icon(
                            Icons.memory_rounded,
                            size: 16,
                            color:
                            state.selectedNodeId == id
                                ? AppColors.leaf
                                : AppColors.mute,
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: Text(
                              id,
                              style: AppType.inter(
                                13,
                                weight:
                                state.selectedNodeId == id
                                    ? 650
                                    : 450,
                                color: AppColors.ink,
                              ),
                            ),
                          ),

                          if (state.selectedNodeId == id)
                            const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: AppColors.leaf,
                            ),
                        ],
                      ),
                    ),
                ],
              ),

              const SizedBox(width: 2),

              // ----------------------------------------------
              // MANUAL REFRESH
              // ----------------------------------------------

              AppIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Muat ulang data',
                loading: state.isManualRefreshing,
                onPressed: () {
                  state.refresh(manual: true);
                },
              ),

              const SizedBox(width: 2),

              // ----------------------------------------------
              // SETTINGS BUTTON
              // ----------------------------------------------

              AppIconButton(
                icon: Icons.tune_rounded,
                tooltip: 'Pengaturan',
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
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(
          top: BorderSide(
            color: AppColors.line,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              // ----------------------------------------------
              // DASHBOARD
              // ----------------------------------------------

              _NavItem(
                label: 'Dashboard',
                icon: Icons.dashboard_outlined,
                activeIcon: Icons.dashboard_rounded,
                selected: index == 0,
                onTap: () => onChanged(0),
              ),

              // ----------------------------------------------
              // STATISTICS
              // ----------------------------------------------

              _NavItem(
                label: 'Statistik',
                icon: Icons.insights_outlined,
                activeIcon: Icons.insights_rounded,
                selected: index == 1,
                onTap: () => onChanged(1),
              ),

              // ----------------------------------------------
              // PUMP HISTORY
              // ----------------------------------------------

              _NavItem(
                label: 'Pompa',
                icon: Icons.history_outlined,
                activeIcon: Icons.history_rounded,
                selected: index == 2,
                onTap: () => onChanged(2),
              ),

              // ----------------------------------------------
              // VISION HUB
              // ----------------------------------------------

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
    final duration = MediaQuery.disableAnimationsOf(context)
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
          scale: 0.98,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ----------------------------------------------
              // NAVIGATION ICON
              // ----------------------------------------------

              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                width: 42,
                height: 26,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.leafLight
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  selected ? activeIcon : icon,
                  size: 19,
                  color: selected
                      ? AppColors.leafDark
                      : AppColors.mute,
                ),
              ),

              const SizedBox(height: 3),

              // ----------------------------------------------
              // NAVIGATION LABEL
              // ----------------------------------------------

              AnimatedDefaultTextStyle(
                duration: duration,
                curve: Curves.easeOut,
                style: AppType.inter(
                  10,
                  weight: selected ? 650 : 550,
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
    );
  }
}
