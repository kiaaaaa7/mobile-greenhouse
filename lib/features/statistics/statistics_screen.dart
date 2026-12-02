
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

  // ==========================================================
  // LOAD STATISTICS
  // ==========================================================

  void _load() {
    if (!mounted || !widget.active) return;

    widget.state.refreshStatistics();
  }

  // ==========================================================
  // EXPORT EXCEL
  // ==========================================================

  Future<void> _export(BuildContext buttonContext) async {
    if (_exporting) return;

    setState(() {
      _exporting = true;
    });

    final renderObject = buttonContext.findRenderObject();
    final box = renderObject is RenderBox ? renderObject : null;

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
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.forestDeep,
        ),
      );
    } on ExportException catch (error) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _exporting = false;
        });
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
            // PAGE HEADER
            // ------------------------------------------------

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: PageTitle(
                eyebrow: 'GREENHOUSE ANALYTICS',
                title: 'Tren & analisis',
                subtitle: 'Riwayat pembacaan sensor greenhouse',
                trailing: StatusChip(
                  label: demo ? 'Data demo' : 'REST API',
                  tone: demo ? ChipTone.demo : ChipTone.info,
                  icon: demo
                      ? Icons.science_outlined
                      : Icons.cloud_outlined,
                ),
              ),
            ),

            const SizedBox(height: 15),

            // ------------------------------------------------
            // RANGE AND EXPORT CONTROLS
            // ------------------------------------------------

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(14),
                    bottomRight: Radius.circular(19),
                    bottomLeft: Radius.circular(14),
                  ),
                  border: Border.all(
                    color: AppColors.line.withValues(alpha: 0.78),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.leafDark.withValues(alpha: 0.035),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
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
                        final exportDisabled = _exporting ||
                            !state.statsHasData ||
                            state.statsLoading;

                        return Tooltip(
                          message: 'Unduh Excel (.xlsx)',
                          child: PressScale(
                            onTap: exportDisabled
                                ? null
                                : () {
                              tapHaptic();
                              _export(buttonContext);
                            },
                            haptic: false,
                            child: AnimatedContainer(
                              duration: const Duration(
                                milliseconds: 160,
                              ),
                              height: 43,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                              ),
                              decoration: BoxDecoration(
                                color: exportDisabled
                                    ? AppColors.skeleton
                                    : AppColors.leafLight,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(14),
                                  topRight: Radius.circular(10),
                                  bottomRight: Radius.circular(14),
                                  bottomLeft: Radius.circular(10),
                                ),
                                border: Border.all(
                                  color: exportDisabled
                                      ? AppColors.line
                                      : AppColors.leaf.withValues(
                                    alpha: 0.16,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_exporting)
                                    const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.leafDark,
                                      ),
                                    )
                                  else
                                    const Icon(
                                      Icons.file_download_outlined,
                                      size: 17,
                                      color: AppColors.leafDark,
                                    ),

                                  const SizedBox(width: 5),

                                  Text(
                                    _exporting ? 'Proses' : 'Excel',
                                    style: AppType.inter(
                                      10.5,
                                      weight: 700,
                                      color: exportDisabled
                                          ? AppColors.mute
                                          : AppColors.leafDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 5),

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
                    13,
                    16,
                    28,
                  ),
                  children: [
                    // ----------------------------------------
                    // DATA SOURCE INFORMATION
                    // ----------------------------------------

                    if (demo) ...[
                      NoticeBanner(
                        title: 'Mode demo statistik',
                        message:
                        'Tren sensor dan pemakaian aktuator '
                            'berasal dari data simulasi, bukan '
                            'riwayat perangkat sebenarnya.',
                        tone: NoticeTone.demo,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // ----------------------------------------
                    // ERROR INFORMATION
                    // ----------------------------------------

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

                    // ----------------------------------------
                    // LOADING, EMPTY, OR LOADED
                    // ----------------------------------------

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

    // The selector uses only IDs from DhtSensorIds.all.
    // DHT_05 and unknown API identifiers are never added.

    final availableDhtIds = DhtSensorIds.all
        .map((id) => id.trim().toUpperCase())
        .toList(growable: false);

    // Validate current selection.
    final normalizedSelectedDhtId =
    selectedDhtId.trim().toUpperCase();

    final effectiveDhtId =
    availableDhtIds.contains(normalizedSelectedDhtId)
        ? normalizedSelectedDhtId
        : availableDhtIds.first;

    // --------------------------------------------------------
    // BUILD CHART READINGS
    // --------------------------------------------------------

    // Temperature and humidity use the selected DHT22.
    // They do not use the main ESP node temperature/humidity.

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

        // Missing selected sensor readings are omitted.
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
      // Missing BH1750 readings are not converted to zero lux.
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

    // Lux has no predefined normal threshold.
    // Its status indicates data availability.

    final String statusLabel;
    final ChipTone statusTone;

    if (metric == SensorKind.lux) {
      statusLabel = latest == null ? 'Tanpa data' : 'Terukur';
      statusTone =
      latest == null ? ChipTone.neutral : ChipTone.info;
    } else {
      switch (latestStatus) {
        case SensorStatus.normal:
          statusLabel = 'Normal';
          statusTone = ChipTone.success;
        case SensorStatus.warning:
          statusLabel = 'Waspada';
          statusTone = ChipTone.warning;
        case SensorStatus.unknown:
          statusLabel = 'Tanpa data';
          statusTone = ChipTone.neutral;
      }
    }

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

    final isDhtMetric =
        metric == SensorKind.temperature ||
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
    // CONTENT
    // --------------------------------------------------------

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ----------------------------------------------------
        // INTRODUCTION
        // ----------------------------------------------------

        const _StatisticsSectionLabel(
          label: 'DATA EXPLORATION',
        ),

        const SizedBox(height: 7),

        Text(
          'Analisis parameter sensor',
          style: AppType.fraunces(
            21,
            color: AppColors.ink,
          ).copyWith(
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          'Pilih parameter dan sumber sensor untuk '
              'melihat perubahan pembacaan dalam rentang waktu.',
          style: AppType.inter(
            11,
            color: AppColors.mute,
            height: 1.5,
          ),
        ),

        const SizedBox(height: 17),

        // ----------------------------------------------------
        // METRIC SELECTOR
        // ----------------------------------------------------

        _SelectorHeading(
          title: 'Parameter sensor',
          trailing: '${metrics.length} parameter',
        ),

        const SizedBox(height: 9),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var index = 0; index < metrics.length; index++) ...[
                _MetricPill(
                  label: metrics[index].label,
                  selected: metrics[index].kind == metric,
                  onTap: () {
                    onMetricChanged(metrics[index].kind);
                  },
                ),
                if (index != metrics.length - 1)
                  const SizedBox(width: 8),
              ],
            ],
          ),
        ),

        // ----------------------------------------------------
        // FOUR DHT22 SELECTOR
        // ----------------------------------------------------

        if (isDhtMetric) ...[
          const SizedBox(height: 17),

          _SelectorHeading(
            title: 'Sumber sensor DHT22',
            trailing: '4 sensor',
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
                    selected:
                    availableDhtIds[index] == effectiveDhtId,
                    onTap: () {
                      onDhtChanged(availableDhtIds[index]);
                    },
                    compact: true,
                  ),
                  if (index != availableDhtIds.length - 1)
                    const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],

        // ----------------------------------------------------
        // BH1750 SOURCE
        // ----------------------------------------------------

        if (isLuxMetric) ...[
          const SizedBox(height: 17),

          _SelectorHeading(
            title: 'Sumber data cahaya',
            trailing: 'BH1750',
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

        const SizedBox(height: 16),

        // ----------------------------------------------------
        // CHART CARD
        // ----------------------------------------------------

        _StatisticsChartCard(
          readings: readings,
          samples: samples,
          spec: spec,
          metric: metric,
          range: range,
          effectiveDhtId: effectiveDhtId,
          luxSensorId: luxSensorId,
          isDhtMetric: isDhtMetric,
          isLuxMetric: isLuxMetric,
          accent: accent,
          statusLabel: statusLabel,
          statusTone: statusTone,
          axisLabel: axisLabel,
          tooltipLabel: tooltipLabel,
        ),

        // ----------------------------------------------------
        // SUMMARY STATISTICS
        // ----------------------------------------------------

        if (summary != null) ...[
          const SizedBox(height: 15),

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

        const SizedBox(height: 15),

        _UsageCard(
          state: state,
          demo: demo,
        ),
      ],
    );
  }
}

// ============================================================
// STATISTICS SECTION LABEL
// ============================================================

class _StatisticsSectionLabel extends StatelessWidget {
  const _StatisticsSectionLabel({
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: AppColors.leaf,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(7),
              topRight: Radius.circular(2),
              bottomRight: Radius.circular(7),
              bottomLeft: Radius.circular(2),
            ),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: AppType.inter(
            9,
            weight: 700,
            color: AppColors.leaf,
            letterSpacing: 1.3,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SELECTOR HEADING
// ============================================================

class _SelectorHeading extends StatelessWidget {
  const _SelectorHeading({
    required this.title,
    required this.trailing,
  });

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppType.inter(
              11,
              weight: 700,
              color: AppColors.ink,
            ),
          ),
        ),
        Text(
          trailing,
          style: AppType.inter(
            9.5,
            color: AppColors.mute,
            weight: 550,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// STATISTICS CHART CARD
// ============================================================

class _StatisticsChartCard extends StatelessWidget {
  const _StatisticsChartCard({
    required this.readings,
    required this.samples,
    required this.spec,
    required this.metric,
    required this.range,
    required this.effectiveDhtId,
    required this.luxSensorId,
    required this.isDhtMetric,
    required this.isLuxMetric,
    required this.accent,
    required this.statusLabel,
    required this.statusTone,
    required this.axisLabel,
    required this.tooltipLabel,
  });

  final List<SensorReading> readings;
  final List<ChartSample> samples;
  final SensorSpec spec;
  final SensorKind metric;
  final StatsRange range;
  final String effectiveDhtId;
  final String luxSensorId;
  final bool isDhtMetric;
  final bool isLuxMetric;
  final Color accent;
  final String statusLabel;
  final ChipTone statusTone;
  final String Function(DateTime) axisLabel;
  final String Function(DateTime) tooltipLabel;

  @override
  Widget build(BuildContext context) {
    final chartTitle = isDhtMetric
        ? 'Grafik ${spec.label.toLowerCase()}'
        : isLuxMetric
        ? 'Grafik intensitas cahaya'
        : 'Grafik ${spec.label.toLowerCase()}';

    final chartSource = isDhtMetric
        ? effectiveDhtId
        : isLuxMetric
        ? luxSensorId
        : range.caption;

    return AppSurface(
      padding: const EdgeInsets.fromLTRB(14, 15, 14, 10),
      clip: true,
      child: Stack(
        children: [
          // Abstract chart background.
          Positioned(
            right: -40,
            top: -48,
            child: IgnorePointer(
              child: Container(
                width: 135,
                height: 110,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.045),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(70),
                    topRight: Radius.circular(30),
                    bottomRight: Radius.circular(75),
                    bottomLeft: Radius.circular(35),
                  ),
                ),
              ),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Chart heading.
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.10),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(13),
                        topRight: Radius.circular(9),
                        bottomRight: Radius.circular(14),
                        bottomLeft: Radius.circular(9),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.show_chart_rounded,
                      size: 19,
                      color: accent,
                    ),
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chartTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            12.5,
                            weight: 700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$chartSource · ${range.caption}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.inter(
                            9.5,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 7),

                  StatusChip(
                    label: statusLabel,
                    tone: statusTone,
                    dense: true,
                  ),
                ],
              ),

              const SizedBox(height: 13),

              // Chart data.
              if (readings.isEmpty)
                _MetricEmpty(
                  metric: metric,
                  sensorId: isDhtMetric ? effectiveDhtId : null,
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

              // Chart legend and explanation.
              if (readings.isNotEmpty) ...[
                const SizedBox(height: 5),

                Container(
                  padding: const EdgeInsets.fromLTRB(
                    10,
                    9,
                    10,
                    9,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.page.withValues(alpha: 0.70),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(13),
                      topRight: Radius.circular(9),
                      bottomRight: Radius.circular(13),
                      bottomLeft: Radius.circular(9),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 3),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.18),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.45),
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),

                      const SizedBox(width: 8),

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
                            9.5,
                            color: AppColors.mute,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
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
        vertical: 40,
        horizontal: 12,
      ),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 53,
              height: 53,
              decoration: BoxDecoration(
                color: AppColors.leafLight.withValues(alpha: 0.7),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(13),
                  bottomRight: Radius.circular(21),
                  bottomLeft: Radius.circular(13),
                ),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.show_chart_rounded,
                size: 26,
                color: AppColors.leafDark,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Belum ada data grafik',
              style: AppType.inter(
                12,
                weight: 700,
                color: AppColors.ink,
              ),
            ),

            const SizedBox(height: 6),

            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppType.inter(
                  10.5,
                  color: AppColors.mute,
                  height: 1.5,
                ),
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
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 1)
        : const Duration(milliseconds: 180);

    return Semantics(
      selected: selected,
      button: true,
      child: PressScale(
        onTap: onTap,
        haptic: false,
        scale: 0.97,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          height: compact ? 37 : 40,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 14,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected
                ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.leaf,
                AppColors.leafDark,
              ],
            )
                : null,
            color: selected ? null : AppColors.card,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14),
              topRight: Radius.circular(10),
              bottomRight: Radius.circular(14),
              bottomLeft: Radius.circular(10),
            ),
            border: Border.all(
              color: selected
                  ? AppColors.leafDark.withValues(alpha: 0.15)
                  : AppColors.line.withValues(alpha: 0.85),
            ),
            boxShadow: selected
                ? [
              BoxShadow(
                color: AppColors.leafDark.withValues(alpha: 0.13),
                blurRadius: 9,
                offset: const Offset(0, 3),
              ),
            ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(
                  Icons.check_rounded,
                  size: compact ? 13 : 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
              ],

              Text(
                label,
                style: AppType.inter(
                  compact ? 10 : 10.5,
                  weight: selected ? 700 : 600,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
            ],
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
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      clip: true,
      child: Stack(
        children: [
          Positioned(
            right: -33,
            top: -48,
            child: Container(
              width: 115,
              height: 90,
              decoration: BoxDecoration(
                color: AppColors.leafLight.withValues(alpha: 0.18),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(58),
                  topRight: Radius.circular(28),
                  bottomRight: Radius.circular(62),
                  bottomLeft: Radius.circular(30),
                ),
              ),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header.
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.leafLight,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(8),
                        bottomRight: Radius.circular(13),
                        bottomLeft: Radius.circular(8),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.functions_rounded,
                      size: 17,
                      color: AppColors.leafDark,
                    ),
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ringkasan statistik',
                          style: AppType.inter(
                            12.5,
                            weight: 700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          range.caption,
                          style: AppType.inter(
                            9.5,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.leafLight.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      '$count data',
                      style: AppType.inter(
                        9.5,
                        weight: 700,
                        color: AppColors.leafDark,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 17),

              // Statistical values.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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

              const SizedBox(height: 15),

              // Threshold information.
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.leafLight.withValues(alpha: 0.65),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(13),
                    topRight: Radius.circular(9),
                    bottomRight: Radius.circular(13),
                    bottomLeft: Radius.circular(9),
                  ),
                  border: Border.all(
                    color: AppColors.leaf.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.eco_outlined,
                      size: 14,
                      color: AppColors.leafDark,
                    ),

                    const SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        spec.thresholdEnabled
                            ? 'Ambang normal ${spec.rangeLabel()}'
                            ' · ${range.caption}'
                            : 'Data pengukuran '
                            '${spec.label.toLowerCase()}'
                            ' · ${range.caption}',
                        style: AppType.inter(
                          10,
                          weight: 600,
                          color: AppColors.leafDark,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
            9.5,
            color: AppColors.mute,
            height: 1.2,
            weight: 550,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.numeric(
            emphasized ? 19 : 17,
            weight: emphasized ? 700 : 600,
            color: emphasized
                ? AppColors.leafDark
                : AppColors.ink,
            height: 1.1,
          ),
        ),

        const SizedBox(height: 3),

        Text(
          unit,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.inter(
            9,
            color: AppColors.mute,
          ),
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
      height: 43,
      margin: const EdgeInsets.symmetric(horizontal: 8),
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
        .reduce((a, b) => a > b ? a : b);

    return AppSurface(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      clip: true,
      child: Stack(
        children: [
          Positioned(
            top: -48,
            right: -35,
            child: Container(
              width: 120,
              height: 95,
              decoration: BoxDecoration(
                color: AppColors.info.withValues(alpha: 0.045),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(60),
                  topRight: Radius.circular(30),
                  bottomRight: Radius.circular(65),
                  bottomLeft: Radius.circular(35),
                ),
              ),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header.
              Row(
                children: [
                  Container(
                    width: 33,
                    height: 33,
                    decoration: BoxDecoration(
                      color: AppColors.infoSoft.withValues(alpha: 0.85),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(8),
                        bottomRight: Radius.circular(13),
                        bottomLeft: Radius.circular(8),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.settings_input_component_rounded,
                      size: 17,
                      color: AppColors.info,
                    ),
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemakaian aktuator',
                          style: AppType.inter(
                            12.5,
                            weight: 700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Durasi aktif perangkat',
                          style: AppType.inter(
                            9.5,
                            color: AppColors.mute,
                          ),
                        ),
                      ],
                    ),
                  ),

                  StatusChip(
                    label: state.statsRange.caption,
                    tone: ChipTone.info,
                    dense: true,
                  ),
                ],
              ),

              const SizedBox(height: 17),

              if (usage == null || usage.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 17,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.page,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(14),
                      topRight: Radius.circular(10),
                      bottomRight: Radius.circular(14),
                      bottomLeft: Radius.circular(10),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 17,
                        color: AppColors.mute,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Server tidak menyertakan data durasi '
                              'aktif aktuator untuk rentang ini.',
                          style: AppType.inter(
                            10.5,
                            color: AppColors.mute,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                // Four actuator entries.
                for (final entry in ActuatorId.values)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: entry == ActuatorId.values.last ? 0 : 15,
                    ),
                    child: _UsageRow(
                      id: entry,
                      minutes: usage[entry] ?? 0,
                      fraction: maxMinutes <= 0
                          ? 0
                          : (usage[entry] ?? 0) / maxMinutes,
                    ),
                  ),

                const SizedBox(height: 14),

                Container(
                  height: 1,
                  color: AppColors.line.withValues(alpha: 0.8),
                ),

                const SizedBox(height: 10),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      demo
                          ? Icons.science_outlined
                          : Icons.cloud_done_outlined,
                      size: 13,
                      color: AppColors.mute,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        demo
                            ? 'Durasi demo, bukan log perangkat sebenarnya.'
                            : 'Durasi aktif yang dilaporkan server '
                            'untuk rentang ini.',
                        style: AppType.inter(
                          9.5,
                          color: AppColors.mute,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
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

    final safeFraction = fraction.isFinite
        ? fraction.clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIconTile(
              icon: icon,
              size: 27,
              radius: 9,
              color: color,
              background: color.withValues(alpha: 0.11),
            ),

            const SizedBox(width: 9),

            Expanded(
              child: Text(
                id.label,
                style: AppType.inter(
                  11,
                  weight: 650,
                  color: AppColors.ink,
                ),
              ),
            ),

            Text(
              Fmt.durationMinutes(minutes),
              style: AppType.numeric(
                11.5,
                weight: 650,
                color: AppColors.ink,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 7,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(
                  color: AppColors.skeleton,
                ),

                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: safeFraction,
                  ),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? const Duration(milliseconds: 1)
                      : const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: value,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              color.withValues(alpha: 0.72),
                              color,
                            ],
                          ),
                        ),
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
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(17),
          bottomRight: Radius.circular(23),
          bottomLeft: Radius.circular(16),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.leafDark.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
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
          width: 210,
          height: 22,
          radius: 8,
        ),

        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(23),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(22),
              bottomLeft: Radius.circular(15),
            ),
            border: Border.all(
              color: AppColors.line.withValues(alpha: 0.75),
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SkeletonBox(
                    width: 32,
                    height: 32,
                    radius: 10,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: SkeletonLine(
                      widthFactor: 0.6,
                      height: 11,
                    ),
                  ),
                  SkeletonBox(
                    width: 65,
                    height: 20,
                    radius: 8,
                  ),
                ],
              ),

              SizedBox(height: 17),

              SkeletonLine(
                widthFactor: 0.35,
                height: 11,
              ),

              SizedBox(height: 10),

              Row(
                children: [
                  SkeletonBox(
                    width: 91,
                    height: 35,
                    radius: 10,
                  ),
                  SizedBox(width: 8),
                  SkeletonBox(
                    width: 91,
                    height: 35,
                    radius: 10,
                  ),
                  SizedBox(width: 8),
                  SkeletonBox(
                    width: 91,
                    height: 35,
                    radius: 10,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 13),

        const SkeletonBox(
          height: 285,
          radius: AppRadius.card,
        ),

        const SizedBox(height: 13),

        const SkeletonBox(
          height: 125,
          radius: AppRadius.card,
        ),

        const SizedBox(height: 13),

        const SkeletonBox(
          height: 210,
          radius: AppRadius.card,
        ),
      ],
    );
  }
}
