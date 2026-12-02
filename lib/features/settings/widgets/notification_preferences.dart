
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

// ============================================================
// NOTIFICATION PREFERENCE VALUES
// ============================================================

@immutable
class NotificationPreferenceValues {
  const NotificationPreferenceValues({
    this.sensorThreshold = true,
    this.sensorOffline = true,
    this.dailyReport = false,
  });

  // Notification when a sensor exceeds its configured threshold.
  final bool sensorThreshold;

  // Notification when a sensor or node becomes disconnected.
  final bool sensorOffline;

  // Daily greenhouse condition report.
  final bool dailyReport;

  // ----------------------------------------------------------
  // COPY WITH
  // ----------------------------------------------------------

  NotificationPreferenceValues copyWith({
    bool? sensorThreshold,
    bool? sensorOffline,
    bool? dailyReport,
  }) {
    return NotificationPreferenceValues(
      sensorThreshold: sensorThreshold ?? this.sensorThreshold,
      sensorOffline: sensorOffline ?? this.sensorOffline,
      dailyReport: dailyReport ?? this.dailyReport,
    );
  }

  // ----------------------------------------------------------
  // JSON SERIALIZATION
  // ----------------------------------------------------------

  Map<String, dynamic> toJson() {
    return {
      'sensorThreshold': sensorThreshold,
      'sensorOffline': sensorOffline,
      'dailyReport': dailyReport,
    };
  }

  factory NotificationPreferenceValues.fromJson(
      Map<String, dynamic> json,
      ) {
    return NotificationPreferenceValues(
      sensorThreshold:
      json['sensorThreshold'] as bool? ?? true,
      sensorOffline:
      json['sensorOffline'] as bool? ?? true,
      dailyReport:
      json['dailyReport'] as bool? ?? false,
    );
  }
}

// ============================================================
// NOTIFICATION PREFERENCES WIDGET
// ============================================================

class NotificationPreferences extends StatefulWidget {
  const NotificationPreferences({
    super.key,
    this.initialValues = const NotificationPreferenceValues(),
    this.onChanged,
    this.enabled = true,
  });

  // Initial values used when no saved preferences exist.
  final NotificationPreferenceValues initialValues;

  // Callback after preferences have been saved successfully.
  final ValueChanged<NotificationPreferenceValues>? onChanged;

  // Disable all switches when necessary.
  final bool enabled;

  @override
  State<NotificationPreferences> createState() =>
      _NotificationPreferencesState();
}

class _NotificationPreferencesState
    extends State<NotificationPreferences> {
  // ==========================================================
  // STORAGE
  // ==========================================================

  static const String _storageKey =
      'i_will_greenhouse_notification_preferences_v1';

  late NotificationPreferenceValues _values;

  bool _loading = true;
  bool _saving = false;

  String? _errorMessage;

  // ==========================================================
  // INITIALIZATION
  // ==========================================================

  @override
  void initState() {
    super.initState();

    _values = widget.initialValues;

    _loadPreferences();
  }

  // ==========================================================
  // LOAD SAVED PREFERENCES
  // ==========================================================

  Future<void> _loadPreferences() async {
    try {
      final preferences =
      await SharedPreferences.getInstance();

      final raw = preferences.getString(_storageKey);

      if (raw == null || raw.isEmpty) {
        if (!mounted) return;

        setState(() {
          _values = widget.initialValues;
          _loading = false;
        });

        return;
      }

      final decoded = jsonDecode(raw);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Format preferensi notifikasi tidak valid.',
        );
      }

      final loadedValues =
      NotificationPreferenceValues.fromJson(decoded);

      if (!mounted) return;

      setState(() {
        _values = loadedValues;
        _loading = false;
        _errorMessage = null;
      });

      widget.onChanged?.call(loadedValues);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _values = widget.initialValues;
        _loading = false;
        _errorMessage =
        'Preferensi tersimpan tidak dapat dimuat. '
            'Nilai awal digunakan.';
      });
    }
  }

  // ==========================================================
  // SAVE PREFERENCES
  // ==========================================================

  Future<void> _savePreferences(
      NotificationPreferenceValues nextValues,
      ) async {
    if (_saving || !widget.enabled) return;

    setState(() {
      _saving = true;
      _errorMessage = null;
    });

    try {
      final preferences =
      await SharedPreferences.getInstance();

      final written = await preferences.setString(
        _storageKey,
        jsonEncode(nextValues.toJson()),
      );

      if (!written) {
        throw StateError(
          'Preferensi notifikasi gagal disimpan.',
        );
      }

      if (!mounted) return;

      setState(() {
        _values = nextValues;
        _saving = false;
        _errorMessage = null;
      });

      widget.onChanged?.call(nextValues);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _errorMessage =
        'Preferensi tidak dapat disimpan. '
            'Periksa penyimpanan perangkat.';
      });
    }
  }

  // ==========================================================
  // TOGGLE PREFERENCES
  // ==========================================================

  Future<void> _toggleSensorThreshold(bool value) {
    return _savePreferences(
      _values.copyWith(
        sensorThreshold: value,
      ),
    );
  }

  Future<void> _toggleSensorOffline(bool value) {
    return _savePreferences(
      _values.copyWith(
        sensorOffline: value,
      ),
    );
  }

  Future<void> _toggleDailyReport(bool value) {
    return _savePreferences(
      _values.copyWith(
        dailyReport: value,
      ),
    );
  }

  // ==========================================================
  // RESET PREFERENCES
  // ==========================================================

  Future<void> _resetPreferences() {
    return _savePreferences(
      const NotificationPreferenceValues(),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ----------------------------------------------------
        // HEADER
        // ----------------------------------------------------

        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Preferensi notifikasi',
                    style: AppType.inter(
                      14,
                      weight: 700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Atur jenis pemberitahuan yang ingin '
                        'kamu terima dari sistem greenhouse.',
                    style: AppType.inter(
                      10.5,
                      color: AppColors.mute,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            TextButton.icon(
              onPressed: _loading || _saving || !widget.enabled
                  ? null
                  : _resetPreferences,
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

        const SizedBox(height: 13),

        // ----------------------------------------------------
        // LOADING
        // ----------------------------------------------------

        if (_loading)
          const _NotificationLoading(),

        // ----------------------------------------------------
        // NOTIFICATION OPTIONS
        // ----------------------------------------------------

        if (!_loading) ...[
          _NotificationPreferenceTile(
            icon: Icons.warning_amber_rounded,
            title: 'Peringatan batas sensor',
            description:
            'Notifikasi saat pembacaan sensor '
                'melewati batas minimum atau maksimum.',
            value: _values.sensorThreshold,
            enabled: widget.enabled && !_saving,
            onChanged: _toggleSensorThreshold,
            color: AppColors.warningFill,
          ),

          const SizedBox(height: 9),

          _NotificationPreferenceTile(
            icon: Icons.sensors_off_outlined,
            title: 'Sensor tidak terhubung',
            description:
            'Peringatan jika sensor atau node '
                'tidak terhubung lebih dari 5 menit.',
            value: _values.sensorOffline,
            enabled: widget.enabled && !_saving,
            onChanged: _toggleSensorOffline,
            color: AppColors.danger,
          ),

          const SizedBox(height: 9),

          _NotificationPreferenceTile(
            icon: Icons.summarize_outlined,
            title: 'Laporan harian',
            description:
            'Ringkasan kondisi sensor dan greenhouse '
                'setiap hari pukul 08.00.',
            value: _values.dailyReport,
            enabled: widget.enabled && !_saving,
            onChanged: _toggleDailyReport,
            color: AppColors.info,
          ),
        ],

        // ----------------------------------------------------
        // SAVE STATUS
        // ----------------------------------------------------

        if (_saving) ...[
          const SizedBox(height: 12),
          const _NotificationSaveIndicator(),
        ],

        // ----------------------------------------------------
        // ERROR MESSAGE
        // ----------------------------------------------------

        if (_errorMessage != null) ...[
          const SizedBox(height: 12),
          _NotificationMessage(
            message: _errorMessage!,
            isError: true,
          ),
        ],

        // ----------------------------------------------------
        // INFORMATION
        // ----------------------------------------------------

        const SizedBox(height: 13),

        const _NotificationMessage(
          message:
          'Preferensi disimpan secara lokal di perangkat ini. '
              'Pengiriman notifikasi aktual memerlukan integrasi '
              'dengan layanan notifikasi dan pemicu dari sistem.',
          isError: false,
        ),
      ],
    );
  }
}

// ============================================================
// NOTIFICATION PREFERENCE TILE
// ============================================================

class _NotificationPreferenceTile extends StatelessWidget {
  const _NotificationPreferenceTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.enabled,
    required this.onChanged,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        12,
        12,
        8,
        12,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(
          AppRadius.card,
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: Row(
        children: [
          // --------------------------------------------------
          // ICON
          // --------------------------------------------------

          Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 19,
              color: color,
            ),
          ),

          const SizedBox(width: 11),

          // --------------------------------------------------
          // TITLE AND DESCRIPTION
          // --------------------------------------------------

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.inter(
                    11.5,
                    weight: 650,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  description,
                  style: AppType.inter(
                    9.5,
                    color: AppColors.mute,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 7),

          // --------------------------------------------------
          // SWITCH
          // --------------------------------------------------

          Switch.adaptive(
            value: value,
            onChanged: enabled ? onChanged : null,
            activeTrackColor: AppColors.leaf,
            inactiveTrackColor: AppColors.skeleton,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// NOTIFICATION LOADING
// ============================================================

class _NotificationLoading extends StatelessWidget {
  const _NotificationLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(
          AppRadius.card,
        ),
        border: Border.all(
          color: AppColors.line,
        ),
      ),
      child: const Row(
        children: [
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.leaf,
            ),
          ),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'Memuat preferensi notifikasi...',
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SAVE INDICATOR
// ============================================================

class _NotificationSaveIndicator extends StatelessWidget {
  const _NotificationSaveIndicator();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox.square(
          dimension: 13,
          child: CircularProgressIndicator(
            strokeWidth: 1.8,
            color: AppColors.leaf,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Menyimpan preferensi...',
          style: AppType.inter(
            10,
            color: AppColors.mute,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// INFORMATION / ERROR MESSAGE
// ============================================================

class _NotificationMessage extends StatelessWidget {
  const _NotificationMessage({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError
        ? AppColors.danger
        : AppColors.mute;

    final background = isError
        ? AppColors.danger.withValues(alpha: 0.07)
        : AppColors.page;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: color.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.info_outline_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppType.inter(
                9.5,
                color: color,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
