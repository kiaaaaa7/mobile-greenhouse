
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/notice_banner.dart';
import '../../core/widgets/page_title.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models.dart';
import '../../state/greenhouse_state.dart';

// ============================================================
// PUMP HISTORY SCREEN
// ============================================================

class PumpHistoryScreen extends StatefulWidget {
  const PumpHistoryScreen({
    super.key,
    required this.state,
  });

  final GreenhouseState state;

  @override
  State<PumpHistoryScreen> createState() =>
      _PumpHistoryScreenState();
}

class _PumpHistoryScreenState extends State<PumpHistoryScreen> {
  // null means all dates.
  // A non-null value means a specific date is selected.
  DateTime? _selectedDate;

  // ==========================================================
  // DATE FILTER
  // ==========================================================

  void _showAllDates() {
    setState(() {
      _selectedDate = null;
    });
  }

  void _showToday() {
    final now = DateTime.now();

    setState(() {
      _selectedDate = DateTime(
        now.year,
        now.month,
        now.day,
      );
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final initialDate = _selectedDate ?? now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(
        now.year,
        now.month,
        now.day,
      ),
      helpText: 'Pilih tanggal riwayat pompa',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.forest,
              onPrimary: Colors.white,
              surface: AppColors.card,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || picked == null) return;

    setState(() {
      _selectedDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
      );
    });
  }

  // ==========================================================
  // FILTER LOGS
  // ==========================================================

  bool _isSameDay(
      DateTime first,
      DateTime second,
      ) {
    final a = first.toLocal();
    final b = second.toLocal();

    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  List<NutrientPumpLog> _filteredLogs(
      List<NutrientPumpLog> logs,
      ) {
    final result = logs.where((log) {
      if (_selectedDate == null) {
        return true;
      }

      return _isSameDay(
        log.startedAt,
        _selectedDate!,
      );
    }).toList();

    // Newest activity first.
    result.sort(
          (a, b) => b.startedAt.compareTo(a.startedAt),
    );

    return result;
  }

  // ==========================================================
  // DURATION CALCULATION
  // ==========================================================

  int _durationOf(
      NutrientPumpLog log,
      DateTime now,
      ) {
    // Pump is still running:
    // calculate elapsed time from start until now.
    if (log.isRunning) {
      final elapsed = now.difference(
        log.startedAt.toLocal(),
      ).inSeconds;

      return elapsed < 0 ? 0 : elapsed;
    }

    // Use recorded/calculated duration when available.
    final recordedDuration = log.calculatedDurationSeconds;

    if (recordedDuration != null) {
      return recordedDuration < 0 ? 0 : recordedDuration;
    }

    // Fallback: calculate duration from start and stop time.
    final stoppedAt = log.stoppedAt;

    if (stoppedAt != null) {
      final elapsed = stoppedAt
          .toLocal()
          .difference(log.startedAt.toLocal())
          .inSeconds;

      return elapsed < 0 ? 0 : elapsed;
    }

    return 0;
  }

  int _totalDuration(
      List<NutrientPumpLog> logs,
      DateTime now,
      ) {
    return logs.fold<int>(
      0,
          (total, log) => total + _durationOf(log, now),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final snapshot = state.snapshot;

        final allLogs =
            snapshot?.pumpLogs ?? const <NutrientPumpLog>[];

        final logs = _filteredLogs(allLogs);

        final now = DateTime.now();

        // ----------------------------------------------------
        // SUMMARY CALCULATIONS
        // ----------------------------------------------------

        final activationCount = logs.length;

        final successfulCount = logs.where((log) {
          return log.succeeded == true;
        }).length;

        final failedCount = logs.where((log) {
          return log.succeeded == false;
        }).length;

        final runningCount = logs.where((log) {
          return log.isRunning;
        }).length;

        final unknownCount = logs.where((log) {
          return !log.isRunning && log.succeeded == null;
        }).length;

        final totalSeconds = _totalDuration(
          logs,
          now,
        );

        final latestLog = logs.isEmpty ? null : logs.first;

        return RefreshIndicator(
          color: AppColors.leaf,
          backgroundColor: AppColors.card,
          onRefresh: () {
            return state.refresh(manual: true);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              16,
              14,
              16,
              30,
            ),
            children: [
              // ------------------------------------------------
              // HEADER
              // ------------------------------------------------

              PageTitle(
                eyebrow: 'Riwayat aktivitas',
                title: 'Pompa nutrisi',
                subtitle: 'Catatan pemberian nutrisi greenhouse',
                trailing: state.isDemo
                    ? const StatusChip(
                  label: 'Data demo',
                  tone: ChipTone.demo,
                  icon: Icons.science_outlined,
                )
                    : const StatusChip(
                  label: 'REST API',
                  tone: ChipTone.info,
                  icon: Icons.cloud_outlined,
                ),
              ),

              const SizedBox(height: 17),

              // ------------------------------------------------
              // OVERVIEW HERO
              // ------------------------------------------------

              _PumpOverview(
                activationCount: activationCount,
                runningCount: runningCount,
                latestLog: latestLog,
                totalDuration: totalSeconds,
                isDemo: state.isDemo,
              ),

              const SizedBox(height: 18),

              // ------------------------------------------------
              // DEMO NOTICE
              // ------------------------------------------------

              if (state.isDemo) ...[
                NoticeBanner(
                  title: 'Mode demo aktif',
                  message:
                  'Riwayat pompa pada halaman ini '
                      'merupakan data simulasi, bukan '
                      'catatan aktivasi perangkat sebenarnya.',
                  tone: NoticeTone.demo,
                ),
                const SizedBox(height: 12),
              ],

              // ------------------------------------------------
              // ERROR NOTICE
              // ------------------------------------------------

              if (state.showErrorBanner) ...[
                NoticeBanner(
                  title: 'Gagal memperbarui data',
                  message: state.error ?? 'Terjadi kesalahan.',
                  tone: NoticeTone.error,
                  actionLabel: 'Muat ulang',
                  onAction: () {
                    state.refresh(manual: true);
                  },
                ),
                const SizedBox(height: 12),
              ],

              // ------------------------------------------------
              // LOADING STATE
              // ------------------------------------------------

              if (state.initialLoading && snapshot == null) ...[
                const _PumpHistorySkeleton(),
              ] else ...[
                // ----------------------------------------------
                // DATE FILTER
                // ----------------------------------------------

                const _SectionHeading(
                  eyebrow: 'PERIODE',
                  title: 'Filter tanggal',
                  subtitle: 'Pilih periode riwayat pompa',
                ),

                const SizedBox(height: 11),

                _DateFilter(
                  selectedDate: _selectedDate,
                  onAll: _showAllDates,
                  onToday: _showToday,
                  onPickDate: _pickDate,
                ),

                const SizedBox(height: 23),

                // ----------------------------------------------
                // SUMMARY
                // ----------------------------------------------

                const _SectionHeading(
                  eyebrow: 'PERFORMA',
                  title: 'Ringkasan aktivitas',
                  subtitle: 'Statistik aktivasi pompa nutrisi',
                ),

                const SizedBox(height: 11),

                _PumpSummary(
                  activationCount: activationCount,
                  totalDuration: totalSeconds,
                  successfulCount: successfulCount,
                  failedCount: failedCount,
                  runningCount: runningCount,
                  unknownCount: unknownCount,
                ),

                const SizedBox(height: 24),

                // ----------------------------------------------
                // HISTORY LIST HEADER
                // ----------------------------------------------

                _SectionHeading(
                  eyebrow: 'CATATAN',
                  title: 'Daftar riwayat',
                  subtitle: _selectedDate == null
                      ? 'Seluruh catatan aktivasi pompa'
                      : _formatDate(_selectedDate!),
                ),

                const SizedBox(height: 12),

                // ----------------------------------------------
                // EMPTY STATE
                // ----------------------------------------------

                if (logs.isEmpty)
                  _PumpHistoryEmpty(
                    hasAnyLogs: allLogs.isNotEmpty,
                    selectedDate: _selectedDate,
                    onReset: _showAllDates,
                    onRefresh: () {
                      state.refresh(manual: true);
                    },
                  )
                else ...[
                  // --------------------------------------------
                  // HISTORY ITEMS
                  // --------------------------------------------

                  for (var index = 0;
                  index < logs.length;
                  index++) ...[
                    _PumpHistoryItem(
                      log: logs[index],
                      durationSeconds: _durationOf(
                        logs[index],
                        now,
                      ),
                      index: index,
                    ),

                    if (index != logs.length - 1)
                      const SizedBox(height: 11),
                  ],
                ],

                const SizedBox(height: 19),

                // ----------------------------------------------
                // INFORMATION
                // ----------------------------------------------

                _PumpHistoryInformation(
                  isDemo: state.isDemo,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// SECTION HEADING
// ============================================================

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 3,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.leaf,
            borderRadius: BorderRadius.circular(5),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: AppType.inter(
                  8.5,
                  weight: 700,
                  color: AppColors.leafDark,
                  height: 1.1,
                  letterSpacing: 1.15,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                title,
                style: AppType.fraunces(
                  18,
                  weight: 600,
                  color: AppColors.ink,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                subtitle,
                style: AppType.inter(
                  10,
                  color: AppColors.mute,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// PUMP OVERVIEW
// ============================================================

class _PumpOverview extends StatelessWidget {
  const _PumpOverview({
    required this.activationCount,
    required this.runningCount,
    required this.latestLog,
    required this.totalDuration,
    required this.isDemo,
  });

  final int activationCount;
  final int runningCount;
  final NutrientPumpLog? latestLog;
  final int totalDuration;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final isRunning = runningCount > 0;

    return Container(
      height: 177,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.forestDeep,
            AppColors.forest,
            AppColors.leafDark,
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(15),
          bottomLeft: Radius.circular(15),
          bottomRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.forestDeep.withValues(alpha: 0.17),
            blurRadius: 19,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative organic shapes.
          Positioned(
            right: -39,
            top: -58,
            child: Container(
              width: 174,
              height: 174,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 24,
                ),
              ),
            ),
          ),

          Positioned(
            right: 34,
            bottom: -89,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lime.withValues(alpha: 0.08),
              ),
            ),
          ),

          Positioned(
            right: 85,
            top: 35,
            child: Transform.rotate(
              angle: -0.55,
              child: Container(
                width: 45,
                height: 83,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.045),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(45),
                    topRight: Radius.circular(5),
                    bottomLeft: Radius.circular(5),
                    bottomRight: Radius.circular(45),
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              19,
              17,
              19,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        size: 19,
                        color: AppColors.lime,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'PUMP ACTIVITY',
                        style: AppType.inter(
                          9,
                          weight: 700,
                          color: Colors.white.withValues(alpha: 0.75),
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isRunning
                            ? AppColors.lime.withValues(alpha: 0.17)
                            : Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: isRunning
                              ? AppColors.lime.withValues(alpha: 0.40)
                              : Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isRunning
                                  ? AppColors.lime
                                  : Colors.white.withValues(alpha: 0.65),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isRunning ? 'AKTIF' : 'MONITORING',
                            style: AppType.inter(
                              8,
                              weight: 700,
                              color: Colors.white,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                Text(
                  '$activationCount',
                  style: AppType.numeric(
                    37,
                    weight: 700,
                    color: Colors.white,
                    height: 1,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  'Total aktivasi pada periode terpilih',
                  style: AppType.inter(
                    9.5,
                    color: Colors.white.withValues(alpha: 0.74),
                  ),
                ),

                const SizedBox(height: 13),

                Row(
                  children: [
                    _HeroMeta(
                      icon: Icons.timer_outlined,
                      label: 'Total durasi',
                      value: _formatDuration(totalDuration),
                    ),

                    Container(
                      width: 1,
                      height: 25,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: Colors.white.withValues(alpha: 0.18),
                    ),

                    _HeroMeta(
                      icon: Icons.autorenew_rounded,
                      label: 'Sedang berjalan',
                      value: '$runningCount pompa',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// HERO META
// ============================================================

class _HeroMeta extends StatelessWidget {
  const _HeroMeta({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(
            icon,
            size: 15,
            color: AppColors.lime,
          ),

          const SizedBox(width: 7),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    8.5,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.numeric(
                    11,
                    weight: 700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DATE FILTER
// ============================================================

class _DateFilter extends StatelessWidget {
  const _DateFilter({
    required this.selectedDate,
    required this.onAll,
    required this.onToday,
    required this.onPickDate,
  });

  final DateTime? selectedDate;
  final VoidCallback onAll;
  final VoidCallback onToday;
  final VoidCallback onPickDate;

  bool get isToday {
    if (selectedDate == null) return false;

    final now = DateTime.now();

    return selectedDate!.year == now.year &&
        selectedDate!.month == now.month &&
        selectedDate!.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.8),
        ),
      ),
      child: Wrap(
        spacing: 7,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _DateChoice(
            label: 'Semua',
            selected: selectedDate == null,
            onTap: onAll,
          ),

          _DateChoice(
            label: 'Hari ini',
            selected: isToday,
            onTap: onToday,
          ),

          OutlinedButton.icon(
            onPressed: onPickDate,
            icon: const Icon(
              Icons.calendar_month_outlined,
              size: 16,
            ),
            label: Text(
              selectedDate != null && !isToday
                  ? _formatShortDate(selectedDate!)
                  : 'Pilih tanggal',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              side: BorderSide(
                color: selectedDate != null && !isToday
                    ? AppColors.leaf
                    : AppColors.line,
              ),
              minimumSize: const Size(0, 37),
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
              ),
              textStyle: AppType.inter(
                10,
                weight: 600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DATE CHOICE
// ============================================================

class _DateChoice extends StatelessWidget {
  const _DateChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.forest : AppColors.page,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: 37,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? AppColors.forest
                  : AppColors.line,
            ),
          ),
          child: Text(
            label,
            style: AppType.inter(
              10,
              weight: 600,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// PUMP SUMMARY
// ============================================================

class _PumpSummary extends StatelessWidget {
  const _PumpSummary({
    required this.activationCount,
    required this.totalDuration,
    required this.successfulCount,
    required this.failedCount,
    required this.runningCount,
    required this.unknownCount,
  });

  final int activationCount;
  final int totalDuration;
  final int successfulCount;
  final int failedCount;
  final int runningCount;
  final int unknownCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                title: 'Total aktivasi',
                value: '$activationCount',
                subtitle: 'Kali aktivasi',
                icon: Icons.repeat_rounded,
                iconColor: AppColors.info,
                index: 0,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: _SummaryCard(
                title: 'Total durasi',
                value: _formatDuration(totalDuration),
                subtitle: 'Waktu pompa aktif',
                icon: Icons.timer_outlined,
                iconColor: AppColors.leaf,
                index: 1,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                title: 'Berhasil',
                value: '$successfulCount',
                subtitle: 'Aktivasi sukses',
                icon: Icons.check_circle_outline_rounded,
                iconColor: AppColors.leaf,
                index: 2,
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: _SummaryCard(
                title: 'Gagal',
                value: '$failedCount',
                subtitle: 'Aktivasi gagal',
                icon: Icons.error_outline_rounded,
                iconColor: AppColors.danger,
                index: 3,
              ),
            ),
          ],
        ),

        if (runningCount > 0 || unknownCount > 0) ...[
          const SizedBox(height: 10),

          if (runningCount > 0)
            _SummaryNotice(
              icon: Icons.autorenew_rounded,
              message: '$runningCount pompa sedang berjalan',
              tone: _SummaryNoticeTone.active,
            ),

          if (runningCount > 0 && unknownCount > 0)
            const SizedBox(height: 7),

          if (unknownCount > 0)
            _SummaryNotice(
              icon: Icons.info_outline_rounded,
              message:
              '$unknownCount aktivasi belum memiliki status hasil.',
              tone: _SummaryNoticeTone.neutral,
            ),
        ],
      ],
    );
  }
}

// ============================================================
// SUMMARY CARD
// ============================================================

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.index,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final int index;

  @override
  Widget build(BuildContext context) {
    final backgrounds = [
      AppColors.cardGreen,
      AppColors.cardWarm,
      AppColors.card,
      AppColors.card,
    ];

    return Container(
      constraints: const BoxConstraints(
        minHeight: 127,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: backgrounds[index],
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(index == 1 ? 12 : 20),
          topRight: Radius.circular(index == 0 ? 12 : 20),
          bottomLeft: Radius.circular(index == 3 ? 12 : 18),
          bottomRight: Radius.circular(index == 2 ? 12 : 18),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.7),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -22,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor.withValues(alpha: 0.055),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 29,
                      height: 29,
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        icon,
                        size: 16,
                        color: iconColor,
                      ),
                    ),

                    const SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.inter(
                          9.5,
                          weight: 600,
                          color: AppColors.mute,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 13),

                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.numeric(
                    21,
                    weight: 700,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    9,
                    color: AppColors.mute,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SUMMARY NOTICE
// ============================================================

enum _SummaryNoticeTone {
  active,
  neutral,
}

class _SummaryNotice extends StatelessWidget {
  const _SummaryNotice({
    required this.icon,
    required this.message,
    required this.tone,
  });

  final IconData icon;
  final String message;
  final _SummaryNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final isActive = tone == _SummaryNoticeTone.active;

    final color = isActive
        ? AppColors.leafDark
        : AppColors.mute;

    final background = isActive
        ? AppColors.leafLight
        : AppColors.page;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: color,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              message,
              style: AppType.inter(
                10,
                weight: 600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PUMP HISTORY ITEM
// ============================================================

class _PumpHistoryItem extends StatelessWidget {
  const _PumpHistoryItem({
    required this.log,
    required this.durationSeconds,
    required this.index,
  });

  final NutrientPumpLog log;
  final int durationSeconds;
  final int index;

  @override
  Widget build(BuildContext context) {
    final isRunning = log.isRunning;
    final isFailed = log.succeeded == false;
    final isSuccessful = log.succeeded == true;
    final isUnknown = !isRunning && log.succeeded == null;

    final Color statusColor = isRunning
        ? AppColors.info
        : isFailed
        ? AppColors.danger
        : isSuccessful
        ? AppColors.leaf
        : AppColors.mute;

    final String statusLabel = isRunning
        ? 'Sedang berjalan'
        : isFailed
        ? 'Gagal'
        : isSuccessful
        ? 'Berhasil'
        : 'Status tidak diketahui';

    final ChipTone statusTone = isRunning
        ? ChipTone.info
        : isFailed
        ? ChipTone.warning
        : isSuccessful
        ? ChipTone.success
        : ChipTone.neutral;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(index.isEven ? 20 : 13),
          topRight: Radius.circular(index.isEven ? 13 : 20),
          bottomLeft: const Radius.circular(15),
          bottomRight: const Radius.circular(15),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.78),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Soft decorative circle.
          Positioned(
            right: -26,
            top: -34,
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColor.withValues(alpha: 0.035),
              ),
            ),
          ),

          // Status rail.
          Positioned(
            left: 0,
            top: 18,
            bottom: 18,
            child: Container(
              width: 3,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              15,
              14,
              14,
              14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ----------------------------------------------
                // DATE AND STATUS
                // ----------------------------------------------

                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: AppColors.mute,
                    ),

                    const SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        _formatDate(log.startedAt),
                        style: AppType.inter(
                          10,
                          weight: 600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),

                    StatusChip(
                      label: statusLabel,
                      tone: statusTone,
                      dense: true,
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                // ----------------------------------------------
                // START TIME AND DURATION
                // ----------------------------------------------

                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            statusColor.withValues(alpha: 0.17),
                            statusColor.withValues(alpha: 0.06),
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(14),
                          topRight: Radius.circular(9),
                          bottomLeft: Radius.circular(9),
                          bottomRight: Radius.circular(14),
                        ),
                      ),
                      child: Icon(
                        Icons.water_drop_rounded,
                        size: 22,
                        color: statusColor,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatTime(log.startedAt),
                            style: AppType.numeric(
                              21,
                              weight: 700,
                              color: AppColors.ink,
                            ),
                          ),

                          const SizedBox(height: 2),

                          Text(
                            'Waktu mulai',
                            style: AppType.inter(
                              9,
                              color: AppColors.mute,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          isRunning
                              ? _formatDuration(durationSeconds)
                              : _formatDuration(durationSeconds),
                          style: AppType.numeric(
                            14,
                            weight: 700,
                            color: isRunning
                                ? AppColors.leafDark
                                : AppColors.ink,
                          ),
                        ),

                        const SizedBox(height: 3),

                        Text(
                          isRunning ? 'Durasi berjalan' : 'Durasi aktif',
                          style: AppType.inter(
                            8.5,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Divider(
                  height: 1,
                  color: AppColors.line.withValues(alpha: 0.85),
                ),

                const SizedBox(height: 12),

                // ----------------------------------------------
                // DETAILS
                // ----------------------------------------------

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _LogDetail(
                        icon: Icons.schedule_rounded,
                        label: 'Jam berhenti',
                        value: log.stoppedAt == null
                            ? 'Belum berhenti'
                            : _formatTime(log.stoppedAt!),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: _LogDetail(
                        icon: Icons.tune_rounded,
                        label: 'Mode pompa',
                        value: log.mode.label,
                      ),
                    ),
                  ],
                ),

                // ----------------------------------------------
                // SERVER MESSAGE
                // ----------------------------------------------

                if (log.message != null &&
                    log.message!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isFailed
                          ? AppColors.danger.withValues(alpha: 0.065)
                          : AppColors.page,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: isFailed
                            ? AppColors.danger.withValues(alpha: 0.13)
                            : AppColors.line.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: isFailed
                              ? AppColors.danger
                              : AppColors.mute,
                        ),

                        const SizedBox(width: 7),

                        Expanded(
                          child: Text(
                            log.message!,
                            style: AppType.inter(
                              10,
                              color: AppColors.ink,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // ----------------------------------------------
                // UNKNOWN RESULT
                // ----------------------------------------------

                if (isUnknown) ...[
                  const SizedBox(height: 10),

                  Text(
                    'Server belum mengirimkan hasil aktivasi pompa.',
                    style: AppType.inter(
                      9.5,
                      color: AppColors.mute,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LOG DETAIL
// ============================================================

class _LogDetail extends StatelessWidget {
  const _LogDetail({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 14,
          color: AppColors.mute,
        ),

        const SizedBox(width: 6),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppType.inter(
                  9,
                  color: AppColors.mute,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  10,
                  weight: 600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// EMPTY HISTORY
// ============================================================

class _PumpHistoryEmpty extends StatelessWidget {
  const _PumpHistoryEmpty({
    required this.hasAnyLogs,
    required this.selectedDate,
    required this.onReset,
    required this.onRefresh,
  });

  final bool hasAnyLogs;
  final DateTime? selectedDate;
  final VoidCallback onReset;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final isFilterEmpty =
        hasAnyLogs && selectedDate != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: EmptyState(
        icon: isFilterEmpty
            ? Icons.event_busy_rounded
            : Icons.history_rounded,
        title: isFilterEmpty
            ? 'Tidak ada aktivitas pada tanggal ini'
            : 'Belum ada riwayat pompa',
        message: isFilterEmpty
            ? 'Tidak ditemukan aktivasi pompa pada '
            '${_formatDate(selectedDate!)}. '
            'Coba pilih tanggal lainnya.'
            : 'Catatan aktivasi pompa nutrisi akan '
            'ditampilkan di halaman ini setelah '
            'data diterima dari sistem.',
        actionLabel: isFilterEmpty
            ? 'Lihat semua riwayat'
            : 'Muat ulang',
        onAction: isFilterEmpty ? onReset : onRefresh,
      ),
    );
  }
}

// ============================================================
// INFORMATION PANEL
// ============================================================

class _PumpHistoryInformation extends StatelessWidget {
  const _PumpHistoryInformation({
    required this.isDemo,
  });

  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(9),
          bottomLeft: Radius.circular(9),
          bottomRight: Radius.circular(14),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.leafLight.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: AppColors.leafDark,
              size: 16,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi riwayat',
                  style: AppType.inter(
                    10,
                    weight: 700,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  isDemo
                      ? 'Data yang tampil merupakan simulasi. '
                      'Jumlah dan durasi aktivasi tidak '
                      'merepresentasikan kondisi perangkat asli.'
                      : 'Riwayat ditampilkan berdasarkan log '
                      'aktivasi pompa yang dikirim oleh server. '
                      'Pastikan server menyimpan waktu mulai, '
                      'waktu berhenti, durasi, dan mode pompa.',
                  style: AppType.inter(
                    9.5,
                    color: AppColors.mute,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// LOADING SKELETON
// ============================================================

class _PumpHistorySkeleton extends StatelessWidget {
  const _PumpHistorySkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(
          height: 177,
          radius: 20,
        ),

        SizedBox(height: 22),

        SkeletonBox(
          width: 130,
          height: 20,
          radius: 7,
        ),

        SizedBox(height: 12),

        SkeletonBox(
          height: 48,
          radius: 12,
        ),

        SizedBox(height: 22),

        SkeletonBox(
          height: 127,
          radius: AppRadius.card,
        ),

        SizedBox(height: 10),

        SkeletonBox(
          height: 127,
          radius: AppRadius.card,
        ),

        SizedBox(height: 22),

        SkeletonBox(
          width: 130,
          height: 20,
          radius: 7,
        ),

        SizedBox(height: 12),

        SkeletonBox(
          height: 205,
          radius: AppRadius.card,
        ),

        SizedBox(height: 12),

        SkeletonBox(
          height: 205,
          radius: AppRadius.card,
        ),
      ],
    );
  }
}

// ============================================================
// DATE FORMAT HELPERS
// ============================================================

const List<String> _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _formatDate(DateTime dateTime) {
  final local = dateTime.toLocal();

  return '${local.day} '
      '${_monthNames[local.month - 1]} '
      '${local.year}';
}

String _formatShortDate(DateTime dateTime) {
  final local = dateTime.toLocal();

  return '${local.day} '
      '${_monthNames[local.month - 1].substring(0, 3)} '
      '${local.year}';
}

String _formatTime(DateTime dateTime) {
  final local = dateTime.toLocal();

  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');

  return '$hour:$minute';
}

String _formatDuration(int seconds) {
  final safeSeconds = seconds < 0 ? 0 : seconds;

  final hours = safeSeconds ~/ 3600;
  final minutes = (safeSeconds % 3600) ~/ 60;
  final remainingSeconds = safeSeconds % 60;

  if (hours > 0) {
    return '${hours}j ${minutes}m';
  }

  if (minutes > 0) {
    return '${minutes}m ${remainingSeconds}d';
  }

  return '$remainingSeconds detik';
}
