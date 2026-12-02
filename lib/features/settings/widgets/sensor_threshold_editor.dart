
import 'package:flutter/material.dart';

import '../../../core/sensors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

// ============================================================
// SENSOR THRESHOLD RANGE
// ============================================================

@immutable
class SensorThresholdRange {
  const SensorThresholdRange({
    required this.min,
    required this.max,
  });

  final double min;
  final double max;

  Map<String, dynamic> toJson() {
    return {
      'min': min,
      'max': max,
    };
  }

  factory SensorThresholdRange.fromJson(
      Map<String, dynamic> json,
      ) {
    final minValue = json['min'];
    final maxValue = json['max'];

    if (minValue is! num ||
        maxValue is! num ||
        !minValue.isFinite ||
        !maxValue.isFinite) {
      throw const FormatException(
        'Nilai minimum dan maksimum harus berupa angka valid.',
      );
    }

    final min = minValue.toDouble();
    final max = maxValue.toDouble();

    if (min > max) {
      throw const FormatException(
        'Nilai minimum tidak boleh lebih besar dari maksimum.',
      );
    }

    return SensorThresholdRange(
      min: min,
      max: max,
    );
  }
}

// ============================================================
// SENSOR THRESHOLD MAP
// ============================================================

typedef SensorThresholdValues =
Map<SensorKind, SensorThresholdRange>;

// ============================================================
// SENSOR THRESHOLD EDITOR
// ============================================================

class SensorThresholdEditor extends StatefulWidget {
  const SensorThresholdEditor({
    super.key,
    this.initialValues = const {},
    required this.onChanged,
    this.enabled = true,
  });

  // Initial values provided by the settings screen.
  final SensorThresholdValues initialValues;

  // Callback when all editable threshold values are valid.
  final ValueChanged<SensorThresholdValues> onChanged;

  // Disable editing when settings are being saved.
  final bool enabled;

  @override
  State<SensorThresholdEditor> createState() =>
      _SensorThresholdEditorState();
}

// ============================================================
// SENSOR THRESHOLD EDITOR STATE
// ============================================================

class _SensorThresholdEditorState
    extends State<SensorThresholdEditor> {
  late final Map<SensorKind, TextEditingController>
  _minControllers;

  late final Map<SensorKind, TextEditingController>
  _maxControllers;

  // Snapshot of the last initial values received from parent.
  // Used to avoid overwriting active edits on ordinary rebuilds.
  late Map<SensorKind, SensorThresholdRange> _lastInitialValues;

  // ==========================================================
  // INITIALIZATION
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _minControllers = {};
    _maxControllers = {};

    _lastInitialValues = Map.of(widget.initialValues);

    for (final spec in Sensors.all) {
      if (!spec.thresholdEnabled) continue;

      final initial = _initialRange(spec);

      _minControllers[spec.kind] = TextEditingController(
        text: _formatValue(initial.min, spec.decimals),
      );

      _maxControllers[spec.kind] = TextEditingController(
        text: _formatValue(initial.max, spec.decimals),
      );
    }
  }

  // ==========================================================
  // UPDATE INITIAL VALUES
  // ==========================================================

  @override
  void didUpdateWidget(SensorThresholdEditor oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!_sameThresholdValues(
      _lastInitialValues,
      widget.initialValues,
    )) {
      _lastInitialValues = Map.of(widget.initialValues);

      _syncInitialValues();
    }
  }

  bool _sameThresholdValues(
      SensorThresholdValues first,
      SensorThresholdValues second,
      ) {
    if (first.length != second.length) {
      return false;
    }

    for (final entry in first.entries) {
      final other = second[entry.key];

      if (other == null) return false;

      if (entry.value.min != other.min ||
          entry.value.max != other.max) {
        return false;
      }
    }

    return true;
  }

  void _syncInitialValues() {
    for (final spec in Sensors.all) {
      if (!spec.thresholdEnabled) continue;

      final initial = _initialRange(spec);

      _minControllers[spec.kind]?.text =
          _formatValue(initial.min, spec.decimals);

      _maxControllers[spec.kind]?.text =
          _formatValue(initial.max, spec.decimals);
    }
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    for (final controller in _minControllers.values) {
      controller.dispose();
    }

    for (final controller in _maxControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // ==========================================================
  // DEFAULT VALUES
  // ==========================================================

  SensorThresholdRange _initialRange(SensorSpec spec) {
    return widget.initialValues[spec.kind] ??
        SensorThresholdRange(
          min: spec.normalMin,
          max: spec.normalMax,
        );
  }

  // ==========================================================
  // NUMBER FORMAT
  // ==========================================================

  String _formatValue(
      double value,
      int decimals,
      ) {
    if (!value.isFinite) return '';

    return value.toStringAsFixed(decimals);
  }

  double? _parseValue(String value) {
    final normalized = value.trim().replaceAll(',', '.');

    if (normalized.isEmpty) return null;

    final parsed = double.tryParse(normalized);

    if (parsed == null || !parsed.isFinite) {
      return null;
    }

    return parsed;
  }

  // ==========================================================
  // GET CURRENT RANGE
  // ==========================================================

  SensorThresholdRange? _currentRange(SensorSpec spec) {
    final minController = _minControllers[spec.kind];
    final maxController = _maxControllers[spec.kind];

    if (minController == null || maxController == null) {
      return null;
    }

    final min = _parseValue(minController.text);
    final max = _parseValue(maxController.text);

    if (min == null || max == null || min > max) {
      return null;
    }

    return SensorThresholdRange(
      min: min,
      max: max,
    );
  }

  // ==========================================================
  // VALIDATION
  // ==========================================================

  String? _validationMessage(SensorSpec spec) {
    final minController = _minControllers[spec.kind];
    final maxController = _maxControllers[spec.kind];

    if (minController == null || maxController == null) {
      return null;
    }

    final minText = minController.text.trim();
    final maxText = maxController.text.trim();

    if (minText.isEmpty || maxText.isEmpty) {
      return 'Batas minimum dan maksimum wajib diisi.';
    }

    final min = _parseValue(minText);
    final max = _parseValue(maxText);

    if (min == null || max == null) {
      return 'Masukkan angka yang valid.';
    }

    if (min > max) {
      return 'Batas minimum tidak boleh lebih besar '
          'dari batas maksimum.';
    }

    return null;
  }

  // ==========================================================
  // VALIDATE ALL SENSORS
  // ==========================================================

  bool get _hasValidationError {
    return Sensors.all.any((spec) {
      return spec.thresholdEnabled &&
          _validationMessage(spec) != null;
    });
  }

  // ==========================================================
  // EMIT CHANGES
  // ==========================================================

  void _emitChanges() {
    final values = <SensorKind, SensorThresholdRange>{};

    for (final spec in Sensors.all) {
      if (!spec.thresholdEnabled) continue;

      final range = _currentRange(spec);

      // Do not emit incomplete or invalid configurations.
      if (range == null) return;

      values[spec.kind] = range;
    }

    widget.onChanged(
      Map<SensorKind, SensorThresholdRange>.unmodifiable(
        values,
      ),
    );
  }

  void _handleChanged(SensorSpec spec) {
    setState(() {});

    // Emit only when every editable sensor has a valid range.
    if (!_hasValidationError) {
      _emitChanges();
    }
  }

  // ==========================================================
  // RESTORE DEFAULT VALUES
  // ==========================================================

  void _restoreDefaults() {
    if (!widget.enabled) return;

    for (final spec in Sensors.all) {
      if (!spec.thresholdEnabled) continue;

      _minControllers[spec.kind]?.text =
          _formatValue(spec.normalMin, spec.decimals);

      _maxControllers[spec.kind]?.text =
          _formatValue(spec.normalMax, spec.decimals);
    }

    setState(() {});

    _emitChanges();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final editableSensors = Sensors.all
        .where((spec) => spec.thresholdEnabled)
        .toList();

    final unavailableSensors = Sensors.all
        .where((spec) => !spec.thresholdEnabled)
        .toList();

    final hasError = _hasValidationError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ----------------------------------------------------
        // SECTION HEADER
        // ----------------------------------------------------

        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ambang batas sensor',
                    style: AppType.fraunces(
                      19,
                      weight: 600,
                      color: AppColors.ink,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'Atur rentang nilai normal untuk '
                        'memantau kondisi greenhouse.',
                    style: AppType.inter(
                      10.5,
                      color: AppColors.mute,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            TextButton.icon(
              // Reset remains available even when there
              // are validation errors.
              onPressed: widget.enabled
                  ? _restoreDefaults
                  : null,
              icon: const Icon(
                Icons.restart_alt_rounded,
                size: 16,
              ),
              label: const Text('Reset'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.leafDark,
                textStyle: AppType.inter(
                  10.5,
                  weight: 600,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // ----------------------------------------------------
        // EDITABLE SENSOR CARDS
        // ----------------------------------------------------

        for (var index = 0;
        index < editableSensors.length;
        index++) ...[
          _SensorThresholdCard(
            spec: editableSensors[index],
            minController:
            _minControllers[editableSensors[index].kind]!,
            maxController:
            _maxControllers[editableSensors[index].kind]!,
            validationMessage:
            _validationMessage(editableSensors[index]),
            enabled: widget.enabled,
            onChanged: () {
              _handleChanged(editableSensors[index]);
            },
          ),

          if (index != editableSensors.length - 1)
            const SizedBox(height: 10),
        ],

        // ----------------------------------------------------
        // UNAVAILABLE THRESHOLDS
        // ----------------------------------------------------

        if (unavailableSensors.isNotEmpty) ...[
          const SizedBox(height: 15),

          Text(
            'Sensor tanpa ambang batas',
            style: AppType.inter(
              11,
              weight: 650,
              color: AppColors.mute,
            ),
          ),

          const SizedBox(height: 9),

          for (final spec in unavailableSensors)
            _UnavailableThresholdCard(
              spec: spec,
            ),
        ],

        // ----------------------------------------------------
        // VALIDATION INFORMATION
        // ----------------------------------------------------

        const SizedBox(height: 14),

        _ThresholdInformation(
          hasError: hasError,
          enabled: widget.enabled,
        ),
      ],
    );
  }
}

// ============================================================
// THRESHOLD INFORMATION
// ============================================================

class _ThresholdInformation extends StatelessWidget {
  const _ThresholdInformation({
    required this.hasError,
    required this.enabled,
  });

  final bool hasError;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isError = hasError;

    final background = isError
        ? AppColors.danger.withValues(alpha: 0.07)
        : AppColors.leafLight;

    final foreground = isError
        ? AppColors.danger
        : AppColors.leafDark;

    final message = isError
        ? 'Periksa kembali nilai batas minimum dan maksimum. '
        'Perubahan yang belum valid belum dikirim.'
        : !enabled
        ? 'Pengaturan ambang sensor sedang dinonaktifkan.'
        : 'Sensor akan ditandai waspada apabila nilai '
        'pengukuran berada di luar rentang normal '
        'yang ditentukan.';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(8),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(12),
        ),
        border: Border.all(
          color: foreground.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.info_outline_rounded,
            size: 17,
            color: foreground,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              message,
              style: AppType.inter(
                10,
                weight: 500,
                color: foreground,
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
// SENSOR THRESHOLD CARD
// ============================================================

class _SensorThresholdCard extends StatelessWidget {
  const _SensorThresholdCard({
    required this.spec,
    required this.minController,
    required this.maxController,
    required this.validationMessage,
    required this.enabled,
    required this.onChanged,
  });

  final SensorSpec spec;
  final TextEditingController minController;
  final TextEditingController maxController;
  final String? validationMessage;
  final bool enabled;
  final VoidCallback onChanged;

  // ==========================================================
  // INPUT DECORATION
  // ==========================================================

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      suffixText: spec.unit,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 12,
      ),
      labelStyle: AppType.inter(
        10,
        color: AppColors.mute,
      ),
      suffixStyle: AppType.inter(
        10,
        color: AppColors.mute,
      ),
      filled: true,
      fillColor: enabled
          ? AppColors.page
          : AppColors.skeleton.withValues(alpha: 0.35),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.line,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.line,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.leaf,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.danger,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: AppColors.danger,
          width: 1.4,
        ),
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final hasError = validationMessage != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(17),
          topRight: Radius.circular(hasError ? 9 : 13),
          bottomLeft: Radius.circular(hasError ? 9 : 13),
          bottomRight: const Radius.circular(17),
        ),
        border: Border.all(
          color: hasError
              ? AppColors.danger.withValues(alpha: 0.35)
              : AppColors.line.withValues(alpha: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --------------------------------------------------
          // SENSOR INFORMATION
          // --------------------------------------------------

          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.leafLight,
                      AppColors.sageLight,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  spec.icon,
                  size: 19,
                  color: AppColors.leafDark,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spec.label,
                      style: AppType.inter(
                        11.5,
                        weight: 700,
                        color: AppColors.ink,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      spec.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.inter(
                        9.5,
                        color: AppColors.mute,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              if (!enabled)
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 15,
                  color: AppColors.mute,
                ),
            ],
          ),

          const SizedBox(height: 15),

          // --------------------------------------------------
          // MINIMUM AND MAXIMUM INPUT
          // --------------------------------------------------

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minController,
                  enabled: enabled,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onChanged(),
                  style: AppType.numeric(
                    13,
                    weight: 600,
                    color: AppColors.ink,
                  ),
                  decoration: _inputDecoration(
                    'Batas minimum',
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: TextField(
                  controller: maxController,
                  enabled: enabled,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onChanged(),
                  style: AppType.numeric(
                    13,
                    weight: 600,
                    color: AppColors.ink,
                  ),
                  decoration: _inputDecoration(
                    'Batas maksimum',
                  ),
                ),
              ),
            ],
          ),

          // --------------------------------------------------
          // CURRENT VALIDATION
          // --------------------------------------------------

          if (validationMessage != null) ...[
            const SizedBox(height: 9),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: AppColors.danger,
                ),

                const SizedBox(width: 6),

                Expanded(
                  child: Text(
                    validationMessage!,
                    style: AppType.inter(
                      9.5,
                      color: AppColors.danger,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 9),

            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 13,
                  color: AppColors.leafDark,
                ),

                const SizedBox(width: 5),

                Expanded(
                  child: Text(
                    'Rentang default: ${spec.rangeLabel()}',
                    style: AppType.inter(
                      9,
                      color: AppColors.mute,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// UNAVAILABLE THRESHOLD CARD
// ============================================================

class _UnavailableThresholdCard extends StatelessWidget {
  const _UnavailableThresholdCard({
    required this.spec,
  });

  final SensorSpec spec;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: AppColors.skeleton,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              spec.icon,
              size: 18,
              color: AppColors.mute,
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spec.label,
                  style: AppType.inter(
                    10.5,
                    weight: 650,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  'Ambang batas belum ditentukan. '
                      'Pengukuran tetap dapat ditampilkan '
                      'tanpa status normal atau waspada.',
                  style: AppType.inter(
                    9,
                    color: AppColors.mute,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          const Icon(
            Icons.lock_outline_rounded,
            size: 15,
            color: AppColors.mute,
          ),
        ],
      ),
    );
  }
}
