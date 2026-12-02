
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/motion.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_segmented.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/notice_banner.dart';
import '../../data/settings.dart';

// ============================================================
// SETTINGS STORAGE KEYS
// ============================================================

abstract final class _SettingsKeys {
  static const greenhouseName = 'greenhouse_profile_name';
  static const greenhouseLocation = 'greenhouse_profile_location';
  static const timezone = 'greenhouse_timezone';

  static const notifications = 'greenhouse_notifications';
  static const thresholds = 'greenhouse_sensor_thresholds';
}

// ============================================================
// SENSOR THRESHOLD DEFINITIONS
// ============================================================

class _ThresholdDefinition {
  const _ThresholdDefinition({
    required this.key,
    required this.label,
    required this.unit,
  });

  final String key;
  final String label;
  final String unit;
}

const List<_ThresholdDefinition> _thresholdDefinitions = [
  _ThresholdDefinition(
    key: 'dht01_temperature',
    label: 'Suhu DHT22 01',
    unit: '°C',
  ),
  _ThresholdDefinition(
    key: 'dht01_humidity',
    label: 'Kelembapan DHT22 01',
    unit: '%',
  ),
  _ThresholdDefinition(
    key: 'dht02_temperature',
    label: 'Suhu DHT22 02',
    unit: '°C',
  ),
  _ThresholdDefinition(
    key: 'dht02_humidity',
    label: 'Kelembapan DHT22 02',
    unit: '%',
  ),
  _ThresholdDefinition(
    key: 'dht03_temperature',
    label: 'Suhu DHT22 03',
    unit: '°C',
  ),
  _ThresholdDefinition(
    key: 'dht03_humidity',
    label: 'Kelembapan DHT22 03',
    unit: '%',
  ),
  _ThresholdDefinition(
    key: 'dht04_temperature',
    label: 'Suhu DHT22 04',
    unit: '°C',
  ),
  _ThresholdDefinition(
    key: 'dht04_humidity',
    label: 'Kelembapan DHT22 04',
    unit: '%',
  ),
  _ThresholdDefinition(
    key: 'dht05_temperature',
    label: 'Suhu DHT22 05',
    unit: '°C',
  ),
  _ThresholdDefinition(
    key: 'dht05_humidity',
    label: 'Kelembapan DHT22 05',
    unit: '%',
  ),
  _ThresholdDefinition(
    key: 'lux',
    label: 'Intensitas cahaya BH1750',
    unit: 'lux',
  ),
  _ThresholdDefinition(
    key: 'ph',
    label: 'pH air',
    unit: 'pH',
  ),
  _ThresholdDefinition(
    key: 'tds',
    label: 'Nutrisi air (TDS)',
    unit: 'ppm',
  ),
  _ThresholdDefinition(
    key: 'turbidity',
    label: 'Kekeruhan air',
    unit: 'NTU',
  ),
  _ThresholdDefinition(
    key: 'water_level',
    label: 'Level tangki',
    unit: '%',
  ),
];

// ============================================================
// NOTIFICATION DEFINITIONS
// ============================================================

const Map<String, bool> _defaultNotifications = {
  'sensor_threshold': true,
  'sensor_offline': true,
  'daily_report': false,
};

const Map<String, String> _notificationTitles = {
  'sensor_threshold': 'Peringatan batas sensor',
  'sensor_offline': 'Sensor tidak terhubung',
  'daily_report': 'Laporan harian',
};

const Map<String, String> _notificationDescriptions = {
  'sensor_threshold':
  'Peringatan ketika nilai sensor melewati batas minimum atau maksimum.',
  'sensor_offline':
  'Peringatan ketika node atau sensor tidak terhubung.',
  'daily_report':
  'Ringkasan kondisi greenhouse setiap pukul 08.00.',
};

// ============================================================
// SHOW SETTINGS SHEET
// ============================================================

Future<bool?> showSettingsSheet(
    BuildContext context,
    SettingsController controller,
    ) {
  return showAppSheet<bool>(
    context,
    builder: (_) => SettingsSheet(
      controller: controller,
    ),
  );
}

// ============================================================
// SETTINGS SHEET
// ============================================================

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.controller,
  });

  final SettingsController controller;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

// ============================================================
// SETTINGS SHEET STATE
// ============================================================

class _SettingsSheetState extends State<SettingsSheet> {
  // ----------------------------------------------------------
  // GENERAL SETTINGS
  // ----------------------------------------------------------

  late DataSourceMode _mode;
  late DemoScenario _scenario;

  late int _intervalMinutes;

  String _timezone = 'WIB (UTC+7)';

  // ----------------------------------------------------------
  // TEXT CONTROLLERS
  // ----------------------------------------------------------

  late final TextEditingController _greenhouseName;
  late final TextEditingController _greenhouseLocation;

  late final TextEditingController _baseUrl;
  late final TextEditingController _streamUrl;
  late final TextEditingController _socketUrl;
  late final TextEditingController _bmkgKey;

  // ----------------------------------------------------------
  // THRESHOLD CONTROLLERS
  // ----------------------------------------------------------

  final Map<String, TextEditingController> _minimumControllers = {};

  final Map<String, TextEditingController> _maximumControllers = {};

  // ----------------------------------------------------------
  // NOTIFICATION PREFERENCES
  // ----------------------------------------------------------

  final Map<String, bool> _notifications = {
    ..._defaultNotifications,
  };

  // ----------------------------------------------------------
  // VALIDATION
  // ----------------------------------------------------------

  String? _baseError;
  String? _streamError;
  String? _socketError;
  String? _profileError;
  String? _thresholdError;
  String? _saveError;

  // ----------------------------------------------------------
  // UI STATES
  // ----------------------------------------------------------

  bool _saving = false;
  bool _loadingLocal = true;
  bool _bmkgKeyVisible = false;

  // ==========================================================
  // INIT STATE
  // ==========================================================

  @override
  void initState() {
    super.initState();

    final settings = widget.controller.settings;

    _mode = settings.mode;
    _scenario = settings.demoScenario;

    _intervalMinutes =
        settings.sensorReadingIntervalMinutes;

    _baseUrl = TextEditingController(
      text: settings.apiBaseUrl,
    );

    _streamUrl = TextEditingController(
      text: settings.visionStreamUrl,
    );

    _socketUrl = TextEditingController(
      text: settings.visionSocketUrl,
    );

    _bmkgKey = TextEditingController(
      text: settings.bmkgApiKey,
    );

    _greenhouseName = TextEditingController(
      text: 'Greenhouse Utama',
    );

    _greenhouseLocation = TextEditingController(
      text: 'Kebun Hidroponik A',
    );

    // Prepare threshold input fields.
    for (final definition in _thresholdDefinitions) {
      _minimumControllers[definition.key] =
          TextEditingController();

      _maximumControllers[definition.key] =
          TextEditingController();
    }

    _loadLocalPreferences();
  }

  // ==========================================================
  // LOAD LOCAL PREFERENCES
  // ==========================================================

  Future<void> _loadLocalPreferences() async {
    try {
      final preferences =
      await SharedPreferences.getInstance();

      final savedName = preferences.getString(
        _SettingsKeys.greenhouseName,
      );

      final savedLocation = preferences.getString(
        _SettingsKeys.greenhouseLocation,
      );

      final savedTimezone = preferences.getString(
        _SettingsKeys.timezone,
      );

      final savedNotifications = preferences.getString(
        _SettingsKeys.notifications,
      );

      final savedThresholds = preferences.getString(
        _SettingsKeys.thresholds,
      );

      // Load greenhouse profile.
      if (savedName != null) {
        _greenhouseName.text = savedName;
      }

      if (savedLocation != null) {
        _greenhouseLocation.text = savedLocation;
      }

      if (savedTimezone != null) {
        _timezone = savedTimezone;
      }

      // Load notification preferences.
      if (savedNotifications != null) {
        final decoded = jsonDecode(savedNotifications);

        if (decoded is Map) {
          for (final key in _defaultNotifications.keys) {
            final value = decoded[key];

            if (value is bool) {
              _notifications[key] = value;
            }
          }
        }
      }

      // Load sensor thresholds.
      if (savedThresholds != null) {
        final decoded = jsonDecode(savedThresholds);

        if (decoded is Map) {
          for (final definition in _thresholdDefinitions) {
            final value = decoded[definition.key];

            if (value is! Map) continue;

            final min = value['min'];
            final max = value['max'];

            _minimumControllers[definition.key]!.text =
                min?.toString() ?? '';

            _maximumControllers[definition.key]!.text =
                max?.toString() ?? '';
          }
        }
      }
    } catch (_) {
      // Keep default local values when stored data
      // cannot be read.
    }

    if (!mounted) return;

    setState(() {
      _loadingLocal = false;
    });
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _greenhouseName.dispose();
    _greenhouseLocation.dispose();

    _baseUrl.dispose();
    _streamUrl.dispose();
    _socketUrl.dispose();
    _bmkgKey.dispose();

    for (final controller in _minimumControllers.values) {
      controller.dispose();
    }

    for (final controller in _maximumControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // ==========================================================
  // VALIDATE THRESHOLDS
  // ==========================================================

  String? _validateThresholds() {
    for (final definition in _thresholdDefinitions) {
      final minimum =
      _minimumControllers[definition.key]!.text.trim();

      final maximum =
      _maximumControllers[definition.key]!.text.trim();

      // Both values can remain empty when a threshold
      // has not been configured yet.
      if (minimum.isEmpty && maximum.isEmpty) {
        continue;
      }

      // Minimum and maximum must be filled together.
      if (minimum.isEmpty || maximum.isEmpty) {
        return '${definition.label}: isi nilai minimum '
            'dan maksimum secara bersamaan.';
      }

      final minValue = double.tryParse(minimum);
      final maxValue = double.tryParse(maximum);

      if (minValue == null || maxValue == null) {
        return '${definition.label}: masukkan angka yang valid.';
      }

      if (minValue > maxValue) {
        return '${definition.label}: nilai minimum '
            'tidak boleh lebih besar dari maksimum.';
      }
    }

    return null;
  }

  // ==========================================================
  // SAVE LOCAL PREFERENCES
  // ==========================================================

  Future<void> _saveLocalPreferences() async {
    final preferences =
    await SharedPreferences.getInstance();

    final thresholds = <String, Map<String, String>>{};

    for (final definition in _thresholdDefinitions) {
      thresholds[definition.key] = {
        'min': _minimumControllers[definition.key]!.text.trim(),
        'max': _maximumControllers[definition.key]!.text.trim(),
      };
    }

    await preferences.setString(
      _SettingsKeys.greenhouseName,
      _greenhouseName.text.trim(),
    );

    await preferences.setString(
      _SettingsKeys.greenhouseLocation,
      _greenhouseLocation.text.trim(),
    );

    await preferences.setString(
      _SettingsKeys.timezone,
      _timezone,
    );

    await preferences.setString(
      _SettingsKeys.notifications,
      jsonEncode(_notifications),
    );

    await preferences.setString(
      _SettingsKeys.thresholds,
      jsonEncode(thresholds),
    );
  }

  // ==========================================================
  // SAVE ALL SETTINGS
  // ==========================================================

  Future<void> _save() async {
    if (_saving) return;

    FocusScope.of(context).unfocus();

    // Validate greenhouse name.
    final greenhouseName = _greenhouseName.text.trim();

    if (greenhouseName.isEmpty) {
      setState(() {
        _profileError = 'Nama greenhouse wajib diisi.';
      });
      return;
    }

    // Validate REST API.
    final baseError = _mode == DataSourceMode.api
        ? UrlRules.validateBase(_baseUrl.text)
        : null;

    // Validate camera configuration.
    final stream = _streamUrl.text.trim();
    final socket = _socketUrl.text.trim();

    final streamError = stream.isEmpty
        ? null
        : UrlRules.validateStream(stream);

    final socketError = socket.isEmpty
        ? null
        : UrlRules.validateSocket(socket);

    // Validate sensor thresholds.
    final thresholdError = _validateThresholds();

    setState(() {
      _baseError = baseError;
      _streamError = streamError;
      _socketError = socketError;
      _profileError = null;
      _thresholdError = thresholdError;
      _saveError = null;
    });

    if (baseError != null ||
        streamError != null ||
        socketError != null ||
        thresholdError != null) {
      return;
    }

    setState(() {
      _saving = true;
    });

    final messenger = ScaffoldMessenger.of(context);

    // Preserve existing settings that are not edited here.
    final next = widget.controller.settings.copyWith(
      mode: _mode,
      demoScenario: _scenario,
      apiBaseUrl: UrlRules.normalizeBase(_baseUrl.text),
      visionStreamUrl: stream,
      visionSocketUrl: socket.isEmpty
          ? ''
          : UrlRules.normalizeSocket(socket),
      bmkgApiKey: _bmkgKey.text.trim(),
      sensorReadingIntervalMinutes: _intervalMinutes,
    );

    try {
      // Save AppSettings through the existing controller.
      await widget.controller.save(next);

      // Save additional local profile, notification,
      // and threshold preferences.
      await _saveLocalPreferences();

      if (!mounted) return;

      Navigator.of(context).pop(true);

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Pengaturan berhasil disimpan.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _saveError =
        'Pengaturan tidak dapat disimpan. '
            'Periksa penyimpanan perangkat dan coba kembali.';
      });
    }
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(
      context,
      AppMotion.quick,
    );

    return AppSheetFrame(
      title: 'Pengaturan',
      subtitle:
      'Kelola profil greenhouse, sensor, interval pembacaan, '
          'notifikasi, koneksi server, dan kamera.',
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _saving || _loadingLocal ? null : _save,
          child: _saving
              ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Text('Simpan pengaturan'),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          // --------------------------------------------------
          // LOADING LOCAL PREFERENCES
          // --------------------------------------------------

          if (_loadingLocal) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 16),
          ],

          // --------------------------------------------------
          // SAVE ERROR
          // --------------------------------------------------

          if (_saveError != null) ...[
            NoticeBanner(
              title: 'Gagal menyimpan',
              message: _saveError!,
              tone: NoticeTone.error,
            ),
            const SizedBox(height: 18),
          ],

          // ==================================================
          // 1. GREENHOUSE PROFILE
          // ==================================================

          const _SheetSection(
            title: 'Profil greenhouse',
            description:
            'Informasi dasar greenhouse yang digunakan '
                'pada aplikasi monitoring.',
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _greenhouseName,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nama greenhouse',
              hintText: 'Greenhouse Utama',
              prefixIcon: Icon(Icons.eco_outlined),
            ),
            onChanged: (_) {
              if (_profileError != null) {
                setState(() => _profileError = null);
              }
            },
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _greenhouseLocation,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Lokasi greenhouse',
              hintText: 'Kebun Hidroponik A',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            key: ValueKey(_timezone),
            initialValue: _timezone,
            decoration: const InputDecoration(
              labelText: 'Zona waktu',
              prefixIcon: Icon(Icons.schedule_rounded),
            ),
            items: const [
              DropdownMenuItem(
                value: 'WIB (UTC+7)',
                child: Text('WIB (UTC+7)'),
              ),
              DropdownMenuItem(
                value: 'WITA (UTC+8)',
                child: Text('WITA (UTC+8)'),
              ),
              DropdownMenuItem(
                value: 'WIT (UTC+9)',
                child: Text('WIT (UTC+9)'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _timezone = value;
              });
            },
          ),

          if (_profileError != null) ...[
            const SizedBox(height: 7),
            Text(
              _profileError!,
              style: AppType.inter(
                11,
                color: AppColors.danger,
              ),
            ),
          ],

          const SizedBox(height: 28),

          // ==================================================
          // 2. SENSOR DATA SOURCE
          // ==================================================

          const _SheetSection(
            title: 'Sumber data sensor',
            description:
            'Data demo dibuat di perangkat dan selalu diberi '
                'label. Mode REST membaca data dari server greenhouse.',
          ),

          AppSegmented<DataSourceMode>(
            options: const [
              SegmentOption(
                DataSourceMode.demo,
                'Data demo',
                icon: Icons.science_outlined,
              ),
              SegmentOption(
                DataSourceMode.api,
                'REST API',
                icon: Icons.cloud_outlined,
              ),
            ],
            selected: _mode,
            onChanged: (value) {
              setState(() {
                _mode = value;
                _baseError = null;
              });
            },
          ),

          AnimatedSize(
            duration: duration,
            curve: AppMotion.easeOut,
            alignment: Alignment.topCenter,
            child: _mode == DataSourceMode.demo
                ? _DemoSettings(
              scenario: _scenario,
              onChanged: (value) {
                setState(() => _scenario = value);
              },
            )
                : _ApiSettings(
              controller: _baseUrl,
              errorText: _baseError,
              onChanged: () {
                if (_baseError != null) {
                  setState(() => _baseError = null);
                }
              },
            ),
          ),

          const SizedBox(height: 28),

          // ==================================================
          // 3. SENSOR READING INTERVAL
          // ==================================================

          const _SheetSection(
            title: 'Interval pembacaan sensor',
            description:
            'Atur interval yang diinginkan untuk pencatatan '
                'dan pembaruan data sensor greenhouse.',
          ),

          const SizedBox(height: 4),

          AppSegmented<int>(
            compact: true,
            options: const [
              SegmentOption(5, '5 menit'),
              SegmentOption(15, '15 menit'),
              SegmentOption(30, '30 menit'),
              SegmentOption(60, '1 jam'),
            ],
            selected: _intervalMinutes,
            onChanged: (value) {
              setState(() {
                _intervalMinutes = value;
              });
            },
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.page,
              borderRadius: BorderRadius.circular(AppRadius.inner),
              border: Border.all(
                color: AppColors.line,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.info,
                  size: 17,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Pilihan interval disimpan di perangkat. '
                        'Penerapan jadwal pembacaan pada ESP32 atau '
                        'backend memerlukan dukungan konfigurasi API.',
                    style: AppType.inter(
                      11,
                      color: AppColors.mute,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ==================================================
          // 4. NOTIFICATIONS
          // ==================================================

          const _SheetSection(
            title: 'Notifikasi',
            description:
            'Atur jenis peringatan yang ingin diaktifkan '
                'pada konfigurasi aplikasi.',
          ),

          const SizedBox(height: 5),

          ..._defaultNotifications.keys.map((key) {
            return _NotificationRow(
              title: _notificationTitles[key]!,
              description: _notificationDescriptions[key]!,
              value: _notifications[key] ?? false,
              onChanged: (value) {
                setState(() {
                  _notifications[key] = value;
                });
              },
            );
          }),

          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.page,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            ),
            child: Text(
              'Preferensi notifikasi ini disimpan secara lokal. '
                  'Pengiriman push notification atau notifikasi sistem '
                  'memerlukan integrasi service notifikasi.',
              style: AppType.inter(
                10.5,
                color: AppColors.mute,
                height: 1.4,
              ),
            ),
          ),

          const SizedBox(height: 28),

          // ==================================================
          // 5. SENSOR THRESHOLDS
          // ==================================================

          const _SheetSection(
            title: 'Batas optimal sensor',
            description:
            'Masukkan nilai minimum dan maksimum untuk '
                'parameter sensor. Biarkan kedua kolom kosong '
                'jika batas belum ditentukan.',
          ),

          const SizedBox(height: 5),

          if (_thresholdError != null) ...[
            NoticeBanner(
              title: 'Periksa batas sensor',
              message: _thresholdError!,
              tone: NoticeTone.error,
            ),
            const SizedBox(height: 10),
          ],

          ..._thresholdDefinitions.map((definition) {
            return _ThresholdEditorRow(
              definition: definition,
              minimumController:
              _minimumControllers[definition.key]!,
              maximumController:
              _maximumControllers[definition.key]!,
              onChanged: () {
                if (_thresholdError != null) {
                  setState(() => _thresholdError = null);
                }
              },
            );
          }),

          const SizedBox(height: 9),

          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.page,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            ),
            child: Text(
              'Batas yang diisi disimpan pada perangkat. '
                  'Penerapan ambang untuk alarm sensor perlu '
                  'disambungkan ke logika monitoring dan backend.',
              style: AppType.inter(
                10.5,
                color: AppColors.mute,
                height: 1.4,
              ),
            ),
          ),

          const SizedBox(height: 28),

          // ==================================================
          // 6. BMKG WEATHER
          // ==================================================

          const _SheetSection(
            title: 'Cuaca BMKG',
            description:
            'Widget cuaca menggunakan prakiraan BMKG untuk '
                'Cikutra, Bandung. API key opsional digunakan '
                'untuk gateway BMKG.',
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _bmkgKey,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            obscureText: !_bmkgKeyVisible,
            decoration: InputDecoration(
              labelText: 'API Key BMKG (opsional)',
              hintText: 'Masukkan API Key BMKG',
              prefixIcon: const Icon(
                Icons.key_rounded,
                size: 20,
              ),
              suffixIcon: IconButton(
                onPressed: () {
                  setState(() {
                    _bmkgKeyVisible = !_bmkgKeyVisible;
                  });
                },
                icon: Icon(
                  _bmkgKeyVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                tooltip: _bmkgKeyVisible
                    ? 'Sembunyikan API key'
                    : 'Tampilkan API key',
              ),
              helperText:
              'Key disimpan hanya di perangkat ini. '
                  'Biarkan kosong untuk memakai endpoint publik BMKG.',
            ),
          ),

          const SizedBox(height: 28),

          // ==================================================
          // 7. VISION HUB CAMERA
          // ==================================================

          const _SheetSection(
            title: 'Vision Hub dan kamera',
            description:
            'Konfigurasikan sumber video MJPEG dan alamat '
                'WebSocket untuk metadata deteksi AI.',
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _streamUrl,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) {
              if (_streamError != null) {
                setState(() => _streamError = null);
              }
            },
            decoration: InputDecoration(
              labelText: 'URL stream MJPEG',
              hintText:
              'http://192.168.1.10:5000/video_feed',
              prefixIcon: const Icon(
                Icons.videocam_outlined,
                size: 20,
              ),
              errorText: _streamError,
              helperText:
              'Contoh: http://alamat-server:5000/video_feed',
            ),
          ),

          const SizedBox(height: 14),

          TextField(
            controller: _socketUrl,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) {
              if (_socketError != null) {
                setState(() => _socketError = null);
              }
            },
            decoration: InputDecoration(
              labelText: 'URL WebSocket metadata (opsional)',
              hintText:
              'ws://192.168.1.10:5000/detections',
              prefixIcon: const Icon(
                Icons.hub_outlined,
                size: 20,
              ),
              errorText: _socketError,
              helperText:
              'Digunakan untuk menerima metadata deteksi AI.',
            ),
          ),

          const SizedBox(height: 24),

          // ==================================================
          // 8. REST API CONTRACT
          // ==================================================

          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.page,
              borderRadius: BorderRadius.circular(AppRadius.inner),
              border: Border.all(
                color: AppColors.line,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kontrak REST yang digunakan',
                  style: AppType.inter(
                    12,
                    weight: 650,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'GET /api/state\n'
                      'GET /api/history?range=day|week|month\n'
                      'GET /api/weather?adm4=32.73.14.1002\n'
                      'POST /api/actuator  { id, on }',
                  style: AppType.inter(
                    11,
                    color: AppColors.mute,
                    height: 1.7,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Interval pembacaan, batas sensor, dan preferensi '
                      'notifikasi saat ini disimpan lokal. Endpoint '
                      'backend untuk menyinkronkan konfigurasi tersebut '
                      'belum termasuk dalam kontrak REST di atas.',
                  style: AppType.inter(
                    10.5,
                    color: AppColors.mute,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ============================================================
// SECTION HEADER
// ============================================================

class _SheetSection extends StatelessWidget {
  const _SheetSection({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppType.inter(
              14,
              weight: 650,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: AppType.inter(
              12,
              color: AppColors.mute,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DEMO SETTINGS
// ============================================================

class _DemoSettings extends StatelessWidget {
  const _DemoSettings({
    required this.scenario,
    required this.onChanged,
  });

  final DemoScenario scenario;
  final ValueChanged<DemoScenario> onChanged;

  @override
  Widget build(BuildContext context) {
    final caption = switch (scenario) {
      DemoScenario.healthy =>
      'Semua sensor dalam ambang normal.',
      DemoScenario.warning =>
      'Beberapa sensor di luar ambang untuk menguji peringatan.',
      DemoScenario.stale =>
      'Pembacaan terakhir dimundurkan 22 menit untuk '
          'menguji status data basi.',
    };

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Skenario demo',
            style: AppType.inter(
              12.5,
              weight: 600,
              color: AppColors.ink,
            ),
          ),

          const SizedBox(height: 8),

          AppSegmented<DemoScenario>(
            compact: true,
            options: const [
              SegmentOption(
                DemoScenario.healthy,
                'Normal',
              ),
              SegmentOption(
                DemoScenario.warning,
                'Waspada',
              ),
              SegmentOption(
                DemoScenario.stale,
                'Data basi',
              ),
            ],
            selected: scenario,
            onChanged: onChanged,
          ),

          const SizedBox(height: 8),

          Text(
            caption,
            style: AppType.inter(
              11.5,
              color: AppColors.mute,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// API SETTINGS
// ============================================================

class _ApiSettings extends StatelessWidget {
  const _ApiSettings({
    required this.controller,
    required this.errorText,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => onChanged(),
            decoration: InputDecoration(
              labelText: 'Base URL API',
              hintText: 'http://192.168.1.10:8000',
              prefixIcon: const Icon(
                Icons.link_rounded,
                size: 20,
              ),
              errorText: errorText,
              helperText:
              'Gunakan alamat server yang dapat dijangkau '
                  'dari ponsel, bukan localhost.',
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// NOTIFICATION ROW
// ============================================================

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.inter(
                    12,
                    weight: 600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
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

          Switch.adaptive(
            value: value,
            activeTrackColor: AppColors.leaf,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SENSOR THRESHOLD EDITOR ROW
// ============================================================

class _ThresholdEditorRow extends StatelessWidget {
  const _ThresholdEditorRow({
    required this.definition,
    required this.minimumController,
    required this.maximumController,
    required this.onChanged,
  });

  final _ThresholdDefinition definition;

  final TextEditingController minimumController;
  final TextEditingController maximumController;

  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  definition.label,
                  style: AppType.inter(
                    11.5,
                    weight: 600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                definition.unit,
                style: AppType.inter(
                  10,
                  color: AppColors.mute,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minimumController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: false,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onChanged(),
                  decoration: const InputDecoration(
                    labelText: 'Minimum',
                    hintText: 'Belum diatur',
                    prefixIcon: Icon(
                      Icons.arrow_downward_rounded,
                      size: 16,
                    ),
                    isDense: true,
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: TextField(
                  controller: maximumController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: false,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => onChanged(),
                  decoration: const InputDecoration(
                    labelText: 'Maksimum',
                    hintText: 'Belum diatur',
                    prefixIcon: Icon(
                      Icons.arrow_upward_rounded,
                      size: 16,
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 11),

          Divider(
            height: 1,
            color: AppColors.line.withValues(alpha: 0.8),
          ),
        ],
      ),
    );
  }
}
