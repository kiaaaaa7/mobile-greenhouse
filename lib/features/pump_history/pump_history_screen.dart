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

class PumpHistoryScreen extends StatefulWidget {
  const PumpHistoryScreen({
    super.key,
    required this.state,
  });

  final GreenhouseState state;

  @override
  State<PumpHistoryScreen> createState() => _PumpHistoryScreenState();
}

class _PumpHistoryScreenState extends State<PumpHistoryScreen> {
  // null means all dates.
  DateTime? _selectedDate;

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

  bool _isSameDay(
    DateTime first,
    DateTime second,
  ) {
    final a = first.toLocal();
    final b = second.toLocal();

    return a.year == b.year && a.month == b.month && a.day == b.day;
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

  int _durationOf(
    NutrientPumpLog log,
    DateTime now,
  ) {
    // A running pump has no stop time yet, so count up to now.
    if (log.isRunning) {
      final elapsed = now.difference(
        log.startedAt.toLocal(),
      ).inSeconds;

      return elapsed < 0 ? 0 : elapsed;
    }

    final recordedDuration = log.calculatedDurationSeconds;

    if (recordedDuration != null) {
      return recordedDuration < 0 ? 0 : recordedDuration;
    }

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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final snapshot = state.snapshot;

        final allLogs = snapshot?.pumpLogs ?? const <NutrientPumpLog>[];

        final logs = _filteredLogs(allLogs);

        final now = DateTime.now();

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
              16,
              16,
              32,
            ),
            children: [
              PageTitle(
                eyebrow: 'AKTIVITAS POMPA',
                title: 'Riwayat pompa nutrisi',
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

              const SizedBox(height: 16),

              _PumpOverview(
                activationCount: activationCount,
                runningCount: runningCount,
                totalDuration: totalSeconds,
              ),

              const SizedBox(height: 16),

              if (state.isDemo) ...[
                NoticeBanner(
                  title: 'Mode demo aktif',
                  message: 'Riwayat pompa pada halaman ini '
                      'merupakan data simulasi, bukan '
                      'catatan aktivasi perangkat sebenarnya.',
                  tone: NoticeTone.demo,
                ),
                const SizedBox(height: 12),
              ],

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

              if (state.initialLoading && snapshot == null) ...[
                const _PumpHistorySkeleton(),
              ] else ...[
                const _SectionHeading(
                  title: 'Filter tanggal',
                  subtitle: 'Pilih periode riwayat pompa',
                ),

                const SizedBox(height: 10),

                _DateFilter(
                  selectedDate: _selectedDate,
                  onAll: _showAllDates,
                  onToday: _showToday,
                  onPickDate: _pickDate,
                ),

                const SizedBox(height: 24),

                const _SectionHeading(
                  title: 'Ringkasan aktivitas',
                  subtitle: 'Statistik aktivasi pompa nutrisi',
                ),

                const SizedBox(height: 10),

                _PumpSummary(
                  activationCount: activationCount,
                  totalDuration: totalSeconds,
                  successfulCount: successfulCount,
                  failedCount: failedCount,
                  runningCount: runningCount,
                  unknownCount: unknownCount,
                ),

                const SizedBox(height: 24),

                _SectionHeading(
                  title: 'Daftar riwayat',
                  subtitle: _selectedDate == null
                      ? 'Seluruh catatan aktivasi pompa'
                      : _formatDate(_selectedDate!),
                ),

                const SizedBox(height: 10),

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
                  for (var index = 0; index < logs.length; index++) ...[
                    _PumpHistoryItem(
                      log: logs[index],
                      durationSeconds: _durationOf(
                        logs[index],
                        now,
                      ),
                    ),

                    if (index != logs.length - 1) const SizedBox(height: 10),
                  ],
                ],

                const SizedBox(height: 20),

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
          style: AppType.heading(
            14,
            weight: 650,
          ),
        ),

        const SizedBox(height: 2),

        Text(
          subtitle,
          style: AppType.caption(),
        ),
      ],
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Icon(
        icon,
        size: 19,
        color: color,
      ),
    );
  }
}

class _PumpOverview extends StatelessWidget {
  const _PumpOverview({
    required this.activationCount,
    required this.runningCount,
    required this.totalDuration,
  });

  final int activationCount;
  final int runningCount;
  final int totalDuration;

  @override
  Widget build(BuildContext context) {
    final isRunning = runningCount > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconTile(
                icon: Icons.water_drop_outlined,
                color: AppColors.forest,
                background: AppColors.leafLight,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total aktivasi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.heading(
                        14,
                        weight: 650,
                      ),
                    ),
                    Text(
                      'Pada periode terpilih',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.caption(),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              StatusChip(
                label: isRunning ? 'Aktif' : 'Monitoring',
                tone: isRunning ? ChipTone.success : ChipTone.neutral,
                dense: true,
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            '$activationCount',
            style: AppType.sensorValue(
              size: 34,
            ),
          ),

          const SizedBox(height: 14),

          const Divider(
            height: 1,
            color: AppColors.line,
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OverviewMeta(
                icon: Icons.timer_outlined,
                label: 'Total durasi',
                value: _formatDuration(totalDuration),
              ),

              const SizedBox(width: 12),

              _OverviewMeta(
                icon: Icons.autorenew_rounded,
                label: 'Sedang berjalan',
                value: '$runningCount pompa',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMeta extends StatelessWidget {
  const _OverviewMeta({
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 16,
            color: AppColors.mute,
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
                  style: AppType.caption(),
                ),

                const SizedBox(height: 2),

                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.numeric(
                    14,
                    weight: 700,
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
    final customDate = selectedDate != null && !isToday;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Wrap(
        spacing: 8,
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
              customDate ? _formatShortDate(selectedDate!) : 'Pilih tanggal',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: customDate ? AppColors.forest : AppColors.ink,
              backgroundColor: customDate ? AppColors.leafLight : null,
              side: BorderSide(
                color: customDate ? AppColors.forest : AppColors.line,
              ),
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
              ),
              textStyle: AppType.inter(
                12.5,
                weight: 600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.forest : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: 44,
              minWidth: 44,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(
                color: selected ? AppColors.forest : AppColors.line,
              ),
            ),
            child: Text(
              label,
              style: AppType.inter(
                12.5,
                weight: 600,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SummaryCard(
                title: 'Total aktivasi',
                value: '$activationCount',
                subtitle: 'Kali aktivasi',
                icon: Icons.repeat_rounded,
                iconColor: AppColors.info,
                iconBackground: AppColors.infoSoft,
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
                iconBackground: AppColors.leafLight,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SummaryCard(
                title: 'Berhasil',
                value: '$successfulCount',
                subtitle: 'Aktivasi sukses',
                icon: Icons.check_circle_outline_rounded,
                iconColor: AppColors.success,
                iconBackground: AppColors.successSoft,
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
                iconBackground: AppColors.dangerSoft,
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

          if (runningCount > 0 && unknownCount > 0) const SizedBox(height: 8),

          if (unknownCount > 0)
            _SummaryNotice(
              icon: Icons.info_outline_rounded,
              message: '$unknownCount aktivasi belum memiliki status hasil.',
              tone: _SummaryNoticeTone.neutral,
            ),
        ],
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconTile(
            icon: icon,
            color: iconColor,
            background: iconBackground,
          ),

          const SizedBox(height: 12),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.sensorValue(
              size: 22,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.inter(
              12.5,
              weight: 650,
              color: AppColors.inkSoft,
            ),
          ),

          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.caption(),
          ),
        ],
      ),
    );
  }
}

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

    final color = isActive ? AppColors.leafDark : AppColors.mute;

    final background = isActive ? AppColors.leafLight : AppColors.cream;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        border: Border.all(color: AppColors.line),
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
                12,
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
                ? AppColors.success
                : AppColors.mute;

    final Color statusSoft = isRunning
        ? AppColors.infoSoft
        : isFailed
            ? AppColors.dangerSoft
            : isSuccessful
                ? AppColors.successSoft
                : AppColors.cream;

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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: AppColors.mute,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  _formatDate(log.startedAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    12.5,
                    weight: 600,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              Flexible(
                child: StatusChip(
                  label: statusLabel,
                  tone: statusTone,
                  dense: true,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _IconTile(
                icon: Icons.water_drop_outlined,
                color: statusColor,
                background: statusSoft,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatTime(log.startedAt),
                      style: AppType.numeric(
                        22,
                        weight: 700,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      'Waktu mulai',
                      style: AppType.caption(),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatDuration(durationSeconds),
                    style: AppType.numeric(
                      15,
                      weight: 700,
                      color: isRunning ? AppColors.leafDark : AppColors.ink,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    isRunning ? 'Durasi berjalan' : 'Durasi aktif',
                    style: AppType.caption(),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          const Divider(
            height: 1,
            color: AppColors.line,
          ),

          const SizedBox(height: 12),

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

          if (log.message != null && log.message!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isFailed ? AppColors.dangerSoft : AppColors.cream,
                borderRadius: BorderRadius.circular(AppRadius.inner),
                border: Border.all(
                  color: AppColors.line,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: isFailed ? AppColors.danger : AppColors.mute,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      log.message!,
                      style: AppType.inter(
                        12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (isUnknown) ...[
            const SizedBox(height: 10),

            Text(
              'Server belum mengirimkan hasil aktivasi pompa.',
              style: AppType.caption(),
            ),
          ],
        ],
      ),
    );
  }
}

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
                style: AppType.caption(),
              ),

              const SizedBox(height: 2),

              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  12.5,
                  weight: 600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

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
    final isFilterEmpty = hasAnyLogs && selectedDate != null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: EmptyState(
        icon: isFilterEmpty ? Icons.event_busy_rounded : Icons.history_rounded,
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
        actionLabel: isFilterEmpty ? 'Lihat semua riwayat' : 'Muat ulang',
        onAction: isFilterEmpty ? onReset : onRefresh,
      ),
    );
  }
}

class _PumpHistoryInformation extends StatelessWidget {
  const _PumpHistoryInformation({
    required this.isDemo,
  });

  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _IconTile(
            icon: Icons.info_outline_rounded,
            color: AppColors.leafDark,
            background: AppColors.leafLight,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi riwayat',
                  style: AppType.heading(
                    14,
                    weight: 650,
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
                  style: AppType.caption(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
          radius: AppRadius.chip,
        ),

        SizedBox(height: 10),

        SkeletonBox(
          height: 68,
          radius: AppRadius.card,
        ),

        SizedBox(height: 24),

        SkeletonBox(
          width: 150,
          height: 20,
          radius: AppRadius.chip,
        ),

        SizedBox(height: 10),

        SkeletonBox(
          height: 128,
          radius: AppRadius.card,
        ),

        SizedBox(height: 10),

        SkeletonBox(
          height: 128,
          radius: AppRadius.card,
        ),

        SizedBox(height: 24),

        SkeletonBox(
          width: 130,
          height: 20,
          radius: AppRadius.chip,
        ),

        SizedBox(height: 10),

        SkeletonBox(
          height: 190,
          radius: AppRadius.card,
        ),

        SizedBox(height: 10),

        SkeletonBox(
          height: 190,
          radius: AppRadius.card,
        ),
      ],
    );
  }
}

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
