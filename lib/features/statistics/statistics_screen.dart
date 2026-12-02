
import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/haptics.dart';
import '../../core/sensors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_icon_button.dart';
import '../../core/widgets/app_segmented.dart';
import '../../core/widgets/app_surface.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/notice_banner.dart';
import '../../core/widgets/page_title.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models.dart';
import '../../state/greenhouse_state.dart';
import 'sensor_chart.dart';
import 'statistics_exporter.dart';
import 'stats_math.dart';

// ============================================================
// STATISTICS SCREEN
// ============================================================

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({
    super.key,
    required this.state,
    required this.active,
  });

  final GreenhouseState state;
  final bool active;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  // Default chart: temperature from the first configured DHT22.
  SensorKind _metric = SensorKind.temperature;
  String _selectedDhtId = DhtSensorIds.dht01;

  bool _exporting = false;

  final StatisticsExporter _exporter = StatisticsExporter();

  @override
  void initState() {
    super.initState();

    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _load();
      });
    }
  }

  @override
  void didUpdateWidget(StatisticsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.active && !oldWidget.active) {
      _load();
    }
  }

  void _load() {
    if (!mounted || !widget.active) return;

    widget.state.refreshStatistics();
  }

  // ==========================================================
  // EXPORT EXCEL
  // ==========================================================

  Future<void> _export(BuildContext buttonContext) async {
    if (_exporting) return;

    setState(() => _exporting = true);

    final box = buttonContext.findRenderObject() as RenderBox?;

    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;

    final messenger = ScaffoldMessenger.of(context);

    try {
      final result = await _exporter.export(
        readings: widget.state.statsReadings,
        range: widget.state.statsRange,
        origin: widget.state.statsOrigin,
        usage: widget.state.statsUsage,
        sharePositionOrigin: origin,
      );

      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Berkas Excel dibuat: ${result.fileName}',
          ),
        ),
      );
    } on ExportException catch (error) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(error.message),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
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

        final demo = state.statsHasData
            ? state.statsOrigin == DataOrigin.demo
            : state.isDemo;

        return Column(
          children: [
            // ------------------------------------------------
            // HEADER
            // ------------------------------------------------

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: PageTitle(
                eyebrow: 'Statistik',
                title: 'Tren & analisis',
                subtitle: 'Riwayat pembacaan sensor greenhouse',
                trailing: demo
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
            ),

            const SizedBox(height: 13),

            // ------------------------------------------------
            // RANGE SELECTOR AND EXPORT
            // ------------------------------------------------

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: AppSegmented<StatsRange>(
                      compact: true,
                      options: const [
                        SegmentOption(
                          StatsRange.today,
                          'Hari ini',
                        ),
                        SegmentOption(
                          StatsRange.week,
                          'Minggu ini',
                        ),
                        SegmentOption(
                          StatsRange.month,
                          'Bulan ini',
                        ),
                      ],
                      selected: state.statsRange,
                      onChanged: state.selectStatsRange,
                    ),
                  ),

                  const SizedBox(width: 8),

                  Builder(
                    builder: (buttonContext) {
                      return Tooltip(
                        message: 'Unduh Excel (.xlsx)',
                        child: OutlinedButton.icon(
                          onPressed: _exporting ||
                              !state.statsHasData ||
                              state.statsLoading
                              ? null
                              : () {
                            tapHaptic();
                            _export(buttonContext);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(84, 44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                            ),
                          ),
                          icon: _exporting
                              ? const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                              : const Icon(
                            Icons.download_rounded,
                            size: 16,
                          ),
                          label: Text(
                            _exporting ? 'Proses' : 'Excel',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 4),

            // ------------------------------------------------
            // STATISTICS CONTENT
            // ------------------------------------------------

            Expanded(
              child: RefreshIndicator(
                color: AppColors.leaf,
                backgroundColor: AppColors.card,
                onRefresh: () {
                  return state.refreshStatistics(force: true);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    24,
                  ),
                  children: [
                    // Demo information.
                    if (demo) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.science_outlined,
                            size: 14,
                            color: AppColors.clay,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Data demo — tren sensor dan '
                                  'pemakaian aktuator disimulasikan '
                                  'di perangkat.',
                              style: AppType.inter(
                                10.5,
                                weight: 550,
                                color: AppColors.clay,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Error information.
                    if (state.statsError != null) ...[
                      NoticeBanner(
                        title: 'Gagal memuat statistik',
                        message: state.statsError!,
                        tone: NoticeTone.error,
                        actionLabel: 'Muat ulang',
                        onAction: () {
                          state.refreshStatistics(force: true);
                        },
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Loading, empty, or loaded state.
                    if (state.statsLoading && !state.statsHasData)
                      const _StatsSkeleton()
                    else if (!state.statsHasData)
                      _StatsEmpty(
                        hasError: state.statsError != null,
                        onRetry: () {
                          state.refreshStatistics(force: true);
                        },
                      )
                    else
                      _StatsContent(
                        state: state,
                        metric: _metric,
                        selectedDhtId: _selectedDhtId,
                        demo: demo,
                        onMetricChanged: (kind) {
                          if (_metric == kind) return;

                          tapHaptic();

                          setState(() {
                            _metric = kind;
                          });
                        },
                        onDhtChanged: (sensorId) {
                          if (_selectedDhtId == sensorId) return;

                          tapHaptic();

                          setState(() {
                            _selectedDhtId = sensorId;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// STATISTICS CONTENT
// ============================================================

class _StatsContent extends StatelessWidget {
  const _StatsContent({
    required this.state,
    required this.metric,
    required this.selectedDhtId,
    required this.demo,
    required this.onMetricChanged,
    required this.onDhtChanged,
  });

  final GreenhouseState state;
  final SensorKind metric;
  final String selectedDhtId;
  final bool demo;
  final ValueChanged<SensorKind> onMetricChanged;
  final ValueChanged<String> onDhtChanged;

  @override
  Widget build(BuildContext context) {
    final spec = Sensors.of(metric);
    final sourceReadings = state.statsReadings;

    // --------------------------------------------------------
    // ONLY FOUR CONFIGURED DHT22 IDENTIFIERS
    // --------------------------------------------------------

    // The available chart selector is controlled exclusively
    // by DhtSensorIds.all from models.dart.
    //
    // DHT_05 and any unknown IDs from the API are not added.

    final availableDhtIds = DhtSensorIds.all
        .map((id) => id.trim().toUpperCase())
        .toList(growable: false);

    // Protect the chart from an invalid selection.
    // This also handles a previously selected ID after
    // the configured sensor list has changed.
    final normalizedSelectedDhtId =
    selectedDhtId.trim().toUpperCase();

    final effectiveDhtId =
    availableDhtIds.contains(normalizedSelectedDhtId)
        ? normalizedSelectedDhtId
        : availableDhtIds.first;

    // --------------------------------------------------------
    // BUILD CHART READINGS
    // --------------------------------------------------------

    // A temperature/humidity chart must use the selected
    // DHT22 value, not the main ESP node reading.
    //
    // Readings without the selected DHT sensor are omitted.
    // Unknown DHT IDs are never used as chart sources.

    final List<SensorReading> readings;

    if (metric == SensorKind.temperature ||
        metric == SensorKind.humidity) {
      readings = <SensorReading>[];

      for (final reading in sourceReadings) {
        DhtSensorReading? selectedDht;

        for (final sensor in reading.dhtSensors) {
          final sensorId = sensor.sensorId.trim().toUpperCase();

          if (sensorId == effectiveDhtId) {
            selectedDht = sensor;
            break;
          }
        }

        if (selectedDht == null) continue;

        readings.add(
          SensorReading(
            timestamp: selectedDht.timestamp,
            temperature: selectedDht.temperature,
            humidity: selectedDht.humidity,
            ph: reading.ph,
            tds: reading.tds,
            turbidity: reading.turbidity,
            waterLevel: reading.waterLevel,
            actuators: reading.actuators,
            dhtSensors: reading.dhtSensors,
            luxMeter: reading.luxMeter,
          ),
        );
      }
    } else if (metric == SensorKind.lux) {
      // Missing BH1750 data must not be interpreted as 0 lux.
      readings = sourceReadings
          .where((reading) => reading.luxMeter != null)
          .toList();
    } else {
      readings = sourceReadings;
    }

    // --------------------------------------------------------
    // CHART DATA AND SUMMARY
    // --------------------------------------------------------

    final samples = StatsMath.samples(
      readings,
      spec,
    );

    final summary = StatsMath.summarize(
      readings,
      spec,
    );

    final latest = readings.isEmpty ? null : readings.last;
    final latestValue = latest?.valueOf(spec.kind);
    final latestStatus = spec.statusFor(latestValue);

    // Lux Meter has no predefined normal threshold.
    // Its status represents data availability instead.
    final statusLabel = metric == SensorKind.lux
        ? latest == null
        ? 'Tanpa data'
        : 'Terukur'
        : switch (latestStatus) {
      SensorStatus.normal => 'Normal',
      SensorStatus.warning => 'Waspada',
      SensorStatus.unknown => 'Tanpa data',
    };

    final statusTone = metric == SensorKind.lux
        ? latest == null
        ? ChipTone.neutral
        : ChipTone.info
        : switch (latestStatus) {
      SensorStatus.normal => ChipTone.success,
      SensorStatus.warning => ChipTone.warning,
      SensorStatus.unknown => ChipTone.neutral,
    };

    final accent = switch (metric) {
      SensorKind.ph ||
      SensorKind.tds ||
      SensorKind.turbidity => AppColors.info,
      _ => AppColors.leaf,
    };

    final range = state.statsRange;

    String axisLabel(DateTime time) {
      return switch (range) {
        StatsRange.today => Fmt.time(time),
        StatsRange.week => Fmt.dayName(time),
        StatsRange.month => Fmt.shortDate(time),
      };
    }

    String tooltipLabel(DateTime time) {
      return switch (range) {
        StatsRange.today => Fmt.time(time),
        StatsRange.week =>
        '${Fmt.dayName(time)}, ${Fmt.shortDate(time)}',
        StatsRange.month => Fmt.shortDate(time),
      };
    }

    // --------------------------------------------------------
    // AVAILABLE METRICS
    // --------------------------------------------------------

    final metrics = [
      Sensors.temperature,
      Sensors.humidity,
      Sensors.lux,
      Sensors.ph,
      Sensors.tds,
      Sensors.turbidity,
    ];

    final isDhtMetric = metric == SensorKind.temperature ||
        metric == SensorKind.humidity;

    final isLuxMetric = metric == SensorKind.lux;

    // --------------------------------------------------------
    // LUX METER IDENTIFIER
    // --------------------------------------------------------

    var luxSensorId = 'LUX_01';

    for (final reading in sourceReadings.reversed) {
      final sensorId = reading.luxMeter?.sensorId.trim();

      if (sensorId != null && sensorId.isNotEmpty) {
        luxSensorId = sensorId.toUpperCase();
        break;
      }
    }

    // --------------------------------------------------------
    // CONTENT LAYOUT
    // --------------------------------------------------------

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ----------------------------------------------------
        // METRIC SELECTOR
        // ----------------------------------------------------

        Text(
          'Pilih parameter sensor',
          style: AppType.inter(
            11,
            weight: 600,
            color: AppColors.mute,
          ),
        ),

        const SizedBox(height: 9),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var index = 0;
              index < metrics.length;
              index++) ...[
                _MetricPill(
                  label: metrics[index].label,
                  selected: metrics[index].kind == metric,
                  onTap: () => onMetricChanged(
                    metrics[index].kind,
                  ),
                ),

                if (index != metrics.length - 1)
                  const SizedBox(width: 7),
              ],
            ],
          ),
        ),

        // ----------------------------------------------------
        // FOUR DHT22 SENSOR SELECTOR
        // ----------------------------------------------------

        if (isDhtMetric) ...[
          const SizedBox(height: 14),

          Text(
            'Pilih sensor DHT22',
            style: AppType.inter(
              11,
              weight: 600,
              color: AppColors.mute,
            ),
          ),

          const SizedBox(height: 9),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0;
                index < availableDhtIds.length;
                index++) ...[
                  _MetricPill(
                    label: availableDhtIds[index],
                    selected: availableDhtIds[index] ==
                        effectiveDhtId,
                    onTap: () => onDhtChanged(
                      availableDhtIds[index],
                    ),
                  ),

                  if (index != availableDhtIds.length - 1)
                    const SizedBox(width: 7),
                ],
              ],
            ),
          ),
        ],

        // ----------------------------------------------------
        // LUX METER SOURCE
        // ----------------------------------------------------

        if (isLuxMetric) ...[
          const SizedBox(height: 14),

          Text(
            'Sumber data cahaya',
            style: AppType.inter(
              11,
              weight: 600,
              color: AppColors.mute,
            ),
          ),

          const SizedBox(height: 9),

          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(
              label: 'BH1750 · $luxSensorId',
              tone: ChipTone.info,
              dense: true,
              icon: Icons.light_mode_outlined,
            ),
          ),
        ],

        const SizedBox(height: 12),

        // ----------------------------------------------------
        // SENSOR CHART
        // ----------------------------------------------------

        AppSurface(
          padding: const EdgeInsets.fromLTRB(
            14,
            13,
            14,
            8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isDhtMetric
                          ? 'Grafik ${spec.label.toLowerCase()} · '
                          '$effectiveDhtId'
                          : isLuxMetric
                          ? 'Grafik intensitas cahaya'
                          : 'Grafik ${spec.label.toLowerCase()}',
                      style: AppType.inter(
                        14,
                        weight: 650,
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

              const SizedBox(height: 3),

              Text(
                isDhtMetric
                    ? '$effectiveDhtId · ${range.caption} · ${spec.unit}'
                    : isLuxMetric
                    ? 'BH1750 · ${range.caption} · ${spec.unit}'
                    : '${range.caption} · ${spec.unit}',
                style: AppType.inter(
                  10.5,
                  color: AppColors.mute,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 8),

              if (readings.isEmpty)
                _MetricEmpty(
                  metric: metric,
                  sensorId: isDhtMetric
                      ? effectiveDhtId
                      : null,
                )
              else
                SensorChart(
                  key: ValueKey(
                    '${spec.kind.name}-${range.name}-'
                        '${isDhtMetric ? effectiveDhtId : luxSensorId}',
                  ),
                  samples: samples,
                  spec: spec,
                  accent: accent,
                  axisLabel: axisLabel,
                  tooltipLabel: tooltipLabel,
                ),

              if (readings.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    36,
                    2,
                    4,
                    4,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.4),
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),

                      const SizedBox(width: 5),

                      Expanded(
                        child: Text(
                          isLuxMetric
                              ? 'Grafik menunjukkan perubahan intensitas '
                              'cahaya yang dibaca sensor $luxSensorId.'
                              : isDhtMetric
                              ? 'Grafik menampilkan data '
                              '${spec.label.toLowerCase()} '
                              'khusus dari $effectiveDhtId.'
                              : 'Area hijau menunjukkan ambang normal '
                              'bila tersedia.',
                          style: AppType.inter(
                            9,
                            color: AppColors.mute,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // ----------------------------------------------------
        // SUMMARY STATISTICS
        // ----------------------------------------------------

        if (summary != null) ...[
          const SizedBox(height: 12),

          _SummaryCard(
            spec: spec,
            summary: summary,
            range: range,
            count: readings.length,
          ),
        ],

        // ----------------------------------------------------
        // ACTUATOR USAGE
        // ----------------------------------------------------

        const SizedBox(height: 12),

        _UsageCard(
          state: state,
          demo: demo,
        ),
      ],
    );
  }
}

// ============================================================
// EMPTY STATE FOR A SPECIFIC METRIC
// ============================================================

class _MetricEmpty extends StatelessWidget {
  const _MetricEmpty({
    required this.metric,
    this.sensorId,
  });

  final SensorKind metric;
  final String? sensorId;

  @override
  Widget build(BuildContext context) {
    final message = metric == SensorKind.lux
        ? 'Belum ada data intensitas cahaya dari '
        'Lux Meter BH1750 pada rentang waktu ini.'
        : sensorId != null
        ? 'Belum ada pembacaan '
        '${Sensors.of(metric).label.toLowerCase()} dari $sensorId '
        'pada rentang waktu ini.'
        : 'Belum ada pembacaan '
        '${Sensors.of(metric).label.toLowerCase()} '
        'pada rentang waktu ini.';

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 42,
        horizontal: 12,
      ),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.show_chart_rounded,
              size: 32,
              color: AppColors.mute,
            ),

            const SizedBox(height: 10),

            Text(
              'Belum ada data grafik',
              style: AppType.inter(
                12,
                weight: 600,
                color: AppColors.ink,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              message,
              textAlign: TextAlign.center,
              style: AppType.inter(
                10.5,
                color: AppColors.mute,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// METRIC SELECTOR PILL
// ============================================================

class _MetricPill extends StatelessWidget {
  const _MetricPill({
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
      selected: selected,
      button: true,
      child: PressScale(
        onTap: onTap,
        haptic: false,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          height: 44,
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.leaf
                : AppColors.card,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected
                  ? AppColors.leaf
                  : AppColors.line.withValues(alpha: 0.85),
            ),
          ),
          child: Text(
            label,
            style: AppType.inter(
              12,
              weight: 600,
              color: selected
                  ? Colors.white
                  : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// SUMMARY CARD
// ============================================================

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.spec,
    required this.summary,
    required this.range,
    required this.count,
  });

  final SensorSpec spec;
  final MetricSummary summary;
  final StatsRange range;
  final int count;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      padding: const EdgeInsets.fromLTRB(
        14,
        13,
        14,
        13,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Ringkasan statistik',
                style: AppType.inter(
                  14,
                  weight: 650,
                  color: AppColors.ink,
                ),
              ),

              const Spacer(),

              Text(
                '$count pembacaan',
                style: AppType.inter(
                  10.5,
                  color: AppColors.mute,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _SummaryValue(
                  label: 'Minimum',
                  value: Fmt.number(
                    summary.min,
                    spec.decimals,
                  ),
                  unit: spec.unit,
                ),
              ),

              const _VerticalRule(),

              Expanded(
                child: _SummaryValue(
                  label: 'Rata-rata',
                  value: Fmt.number(
                    summary.average,
                    spec.decimals,
                  ),
                  unit: spec.unit,
                  emphasized: true,
                ),
              ),

              const _VerticalRule(),

              Expanded(
                child: _SummaryValue(
                  label: 'Maksimum',
                  value: Fmt.number(
                    summary.max,
                    spec.decimals,
                  ),
                  unit: spec.unit,
                ),
              ),
            ],
          ),

          const SizedBox(height: 11),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: AppColors.leafLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.eco_outlined,
                  size: 13,
                  color: AppColors.leafDark,
                ),

                const SizedBox(width: 6),

                Expanded(
                  child: Text(
                    spec.thresholdEnabled
                        ? 'Ambang normal ${spec.rangeLabel()} · '
                        '${range.caption}'
                        : 'Data pengukuran '
                        '${spec.label.toLowerCase()} '
                        '· ${range.caption}',
                    style: AppType.inter(
                      10.5,
                      weight: 550,
                      color: AppColors.leafDark,
                      height: 1.3,
                    ),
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
// SUMMARY VALUE
// ============================================================

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({
    required this.label,
    required this.value,
    required this.unit,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final String unit;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppType.inter(
            10.5,
            color: AppColors.mute,
            height: 1.2,
          ),
        ),

        const SizedBox(height: 3),

        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.numeric(
                  19,
                  weight: emphasized ? 650 : 550,
                  color: AppColors.ink,
                  height: 1.1,
                ),
              ),
            ),

            const SizedBox(width: 2),

            Text(
              unit,
              style: AppType.inter(
                9.5,
                color: AppColors.mute,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// VERTICAL DIVIDER
// ============================================================

class _VerticalRule extends StatelessWidget {
  const _VerticalRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      margin: const EdgeInsets.symmetric(
        horizontal: 9,
      ),
      color: AppColors.line,
    );
  }
}

// ============================================================
// ACTUATOR USAGE CARD
// ============================================================

class _UsageCard extends StatelessWidget {
  const _UsageCard({
    required this.state,
    required this.demo,
  });

  final GreenhouseState state;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final usage = state.statsUsage;

    final entries = usage?.entries.toList() ?? const [];

    final maxMinutes = entries.isEmpty
        ? 0
        : entries
        .map((entry) => entry.value)
        .reduce(
          (a, b) => a > b ? a : b,
    );

    return AppSurface(
      padding: const EdgeInsets.fromLTRB(
        14,
        13,
        14,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Pemakaian aktuator',
                style: AppType.inter(
                  14,
                  weight: 650,
                  color: AppColors.ink,
                ),
              ),

              const Spacer(),

              Text(
                state.statsRange.caption,
                style: AppType.inter(
                  10.5,
                  color: AppColors.mute,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (usage == null || usage.isEmpty)
            Text(
              'Server tidak menyertakan data durasi aktif '
                  'aktuator untuk rentang ini.',
              style: AppType.inter(
                11.5,
                color: AppColors.mute,
                height: 1.45,
              ),
            )
          else
            for (final entry in ActuatorId.values)
              Padding(
                padding: EdgeInsets.only(
                  bottom: entry == ActuatorId.values.last
                      ? 0
                      : 12,
                ),
                child: _UsageRow(
                  id: entry,
                  minutes: usage[entry] ?? 0,
                  fraction: maxMinutes == 0
                      ? 0
                      : (usage[entry] ?? 0) / maxMinutes,
                ),
              ),

          if (usage != null && usage.isNotEmpty) ...[
            const SizedBox(height: 11),

            Text(
              demo
                  ? 'Durasi demo, bukan log perangkat sebenarnya.'
                  : 'Durasi aktif yang dilaporkan server '
                  'untuk rentang ini.',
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
// ACTUATOR USAGE ROW
// ============================================================

class _UsageRow extends StatelessWidget {
  const _UsageRow({
    required this.id,
    required this.minutes,
    required this.fraction,
  });

  final ActuatorId id;
  final int minutes;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (id) {
      ActuatorId.fan => (
      AppColors.info,
      Icons.air_rounded,
      ),
      ActuatorId.light => (
      AppColors.clay,
      Icons.lightbulb_outline_rounded,
      ),
      ActuatorId.waterPump => (
      AppColors.info,
      Icons.waves_rounded,
      ),
      ActuatorId.nutrientPump => (
      AppColors.leaf,
      Icons.science_outlined,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIconTile(
              icon: icon,
              size: 22,
              radius: 7,
              color: color,
              background: color.withValues(alpha: 0.1),
            ),

            const SizedBox(width: 7),

            Expanded(
              child: Text(
                id.label,
                style: AppType.inter(
                  11.5,
                  weight: 550,
                  color: AppColors.ink,
                ),
              ),
            ),

            Text(
              Fmt.durationMinutes(minutes),
              style: AppType.numeric(
                11.5,
                weight: 600,
                color: AppColors.mute,
                height: 1.2,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(
                  color: AppColors.skeleton,
                ),

                TweenAnimationBuilder<double>(
                  tween: Tween(
                    end: fraction.clamp(0.0, 1.0),
                  ),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? const Duration(milliseconds: 1)
                      : const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: value,
                      child: ColoredBox(
                        color: color,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// EMPTY STATISTICS
// ============================================================

class _StatsEmpty extends StatelessWidget {
  const _StatsEmpty({
    required this.hasError,
    required this.onRetry,
  });

  final bool hasError;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.72),
        ),
      ),
      child: EmptyState(
        icon: Icons.insights_rounded,
        title: 'Belum ada data',
        message: hasError
            ? 'Statistik tidak dapat dimuat. '
            'Periksa koneksi atau sumber data.'
            : 'Belum ada pembacaan sensor '
            'untuk rentang waktu ini.',
        actionLabel: 'Muat ulang',
        onAction: onRetry,
      ),
    );
  }
}

// ============================================================
// STATISTICS SKELETON
// ============================================================

class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(
          width: 260,
          height: 34,
          radius: 9,
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: AppColors.line.withValues(alpha: 0.72),
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(widthFactor: 0.4),
              SizedBox(height: 10),
              SkeletonBox(
                height: 200,
                radius: 10,
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        const SkeletonBox(
          height: 118,
          radius: AppRadius.card,
        ),

        const SizedBox(height: 12),

        const SkeletonBox(
          height: 196,
          radius: AppRadius.card,
        ),
      ],
    );
  }
}
