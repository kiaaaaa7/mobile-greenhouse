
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
              28,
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
                const SizedBox(height: 14),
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
                const SizedBox(height: 14),
              ],

              // ------------------------------------------------
              // LOADING STATE
              // ------------------------------------------------

              if (state.initialLoading && snapshot == null) ...[
                const _PumpHistorySkeleton(),
              ] else ...[
                // ------------------------------------------------
                // DATE FILTER
                // ------------------------------------------------

                const _SectionHeading(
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

                const SizedBox(height: 22),

                // ------------------------------------------------
                // SUMMARY
                // ------------------------------------------------

                const _SectionHeading(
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

                // ------------------------------------------------
                // HISTORY LIST HEADER
                // ------------------------------------------------

                _SectionHeading(
                  title: 'Daftar riwayat',
                  subtitle: _selectedDate == null
                      ? 'Seluruh catatan aktivasi pompa'
                      : _formatDate(_selectedDate!),
                ),

                const SizedBox(height: 12),

                // ------------------------------------------------
                // EMPTY STATE
                // ------------------------------------------------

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
                  // ------------------------------------------------
                  // LOG ITEMS
                  // ------------------------------------------------

                  for (var index = 0;
                  index < logs.length;
                  index++) ...[
                    _PumpHistoryItem(
                      log: logs[index],
                      durationSeconds: _durationOf(
                        logs[index],
                        now,
                      ),
                    ),

                    if (index != logs.length - 1)
                      const SizedBox(height: 11),
                  ],
                ],

                const SizedBox(height: 18),

                // ------------------------------------------------
                // INFORMATION
                // ------------------------------------------------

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
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppType.inter(
            14,
            weight: 700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: AppType.inter(
            10.5,
            color: AppColors.mute,
          ),
        ),
      ],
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
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: const Text('Semua'),
          selected: selectedDate == null,
          onSelected: (_) => onAll(),
          selectedColor: AppColors.leafLight,
          backgroundColor: AppColors.card,
          labelStyle: AppType.inter(
            11,
            weight: 600,
            color: selectedDate == null
                ? AppColors.leafDark
                : AppColors.ink,
          ),
          side: BorderSide(
            color: selectedDate == null
                ? AppColors.leaf
                : AppColors.line,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
        ),

        ChoiceChip(
          label: const Text('Hari ini'),
          selected: isToday,
          onSelected: (_) => onToday(),
          selectedColor: AppColors.leafLight,
          backgroundColor: AppColors.card,
          labelStyle: AppType.inter(
            11,
            weight: 600,
            color: isToday
                ? AppColors.leafDark
                : AppColors.ink,
          ),
          side: BorderSide(
            color: isToday
                ? AppColors.leaf
                : AppColors.line,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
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
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
            ),
            textStyle: AppType.inter(
              11,
              weight: 600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
      ],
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
                subtitle: 'Kali',
                icon: Icons.repeat_rounded,
                iconColor: AppColors.info,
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
                subtitle: 'Aktivasi',
                icon: Icons.check_circle_outline_rounded,
                iconColor: AppColors.leaf,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                title: 'Gagal',
                value: '$failedCount',
                subtitle: 'Aktivasi',
                icon: Icons.error_outline_rounded,
                iconColor: AppColors.danger,
              ),
            ),
          ],
        ),

        if (runningCount > 0) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.leafLight,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: AppColors.leaf.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.autorenew_rounded,
                  color: AppColors.leafDark,
                  size: 19,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '$runningCount pompa sedang berjalan',
                    style: AppType.inter(
                      11,
                      weight: 600,
                      color: AppColors.leafDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (unknownCount > 0) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '$unknownCount aktivasi belum memiliki status hasil.',
              style: AppType.inter(
                10,
                color: AppColors.mute,
              ),
            ),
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
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: 116,
      ),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: iconColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    10,
                    weight: 600,
                    color: AppColors.mute,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 11),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.numeric(
              20,
              weight: 700,
              color: AppColors.ink,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            subtitle,
            style: AppType.inter(
              9.5,
              color: AppColors.mute,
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
  });

  final NutrientPumpLog log;
  final int durationSeconds;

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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ----------------------------------------------------
          // DATE AND STATUS
          // ----------------------------------------------------

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: AppColors.mute,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        _formatDate(log.startedAt),
                        style: AppType.inter(
                          11,
                          weight: 600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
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

          // ----------------------------------------------------
          // START TIME AND DURATION
          // ----------------------------------------------------

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.water_drop_rounded,
                  size: 21,
                  color: statusColor,
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTime(log.startedAt),
                      style: AppType.numeric(
                        20,
                        weight: 700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Waktu mulai',
                      style: AppType.inter(
                        9.5,
                        color: AppColors.mute,
                      ),
                    ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    isRunning
                        ? 'Berjalan'
                        : _formatDuration(durationSeconds),
                    style: AppType.numeric(
                      15,
                      weight: 700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Durasi',
                    style: AppType.inter(
                      9.5,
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
            color: AppColors.line,
          ),

          const SizedBox(height: 12),

          // ----------------------------------------------------
          // DETAILS
          // ----------------------------------------------------

          Row(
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

              const SizedBox(width: 8),

              Expanded(
                child: _LogDetail(
                  icon: Icons.tune_rounded,
                  label: 'Mode pompa',
                  value: log.mode.label,
                ),
              ),
            ],
          ),

          // ----------------------------------------------------
          // MESSAGE
          // ----------------------------------------------------

          if (log.message != null &&
              log.message!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isFailed
                    ? AppColors.danger.withValues(alpha: 0.07)
                    : AppColors.page,
                borderRadius: BorderRadius.circular(9),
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

          if (isUnknown) ...[
            const SizedBox(height: 9),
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
          size: 15,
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
                  9.5,
                  color: AppColors.mute,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  10.5,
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
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.mute,
            size: 17,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              isDemo
                  ? 'Data yang tampil merupakan simulasi. '
                  'Jumlah dan durasi aktivasi tidak '
                  'merepresentasikan kondisi perangkat asli.'
                  : 'Riwayat ditampilkan berdasarkan log '
                  'aktivasi pompa yang dikirim oleh server. '
                  'Pastikan server menyimpan waktu mulai, '
                  'waktu berhenti, durasi, dan mode pompa.',
              style: AppType.inter(
                10,
                color: AppColors.mute,
                height: 1.45,
              ),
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
          width: 130,
          height: 20,
          radius: 7,
        ),
        SizedBox(height: 12),
        SkeletonBox(
          height: 45,
          radius: 10,
        ),
        SizedBox(height: 20),
        SkeletonBox(
          height: 116,
          radius: AppRadius.card,
        ),
        SizedBox(height: 10),
        SkeletonBox(
          height: 116,
          radius: AppRadius.card,
        ),
        SizedBox(height: 22),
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
