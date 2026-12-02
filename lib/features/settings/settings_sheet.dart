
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

// Exactly four configured DHT22 sensors.
// DHT_05 is intentionally not included.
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

    _intervalMinutes = settings.sensorReadingIntervalMinutes;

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
      final preferences = await SharedPreferences.getInstance();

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

      // ------------------------------------------------------
      // LOAD GREENHOUSE PROFILE
      // ------------------------------------------------------

      if (savedName != null) {
        _greenhouseName.text = savedName;
      }

      if (savedLocation != null) {
        _greenhouseLocation.text = savedLocation;
      }

      if (savedTimezone != null &&
          _availableTimezones.contains(savedTimezone)) {
        _timezone = savedTimezone;
      }

      // ------------------------------------------------------
      // LOAD NOTIFICATION PREFERENCES
      // ------------------------------------------------------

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

      // ------------------------------------------------------
      // LOAD SENSOR THRESHOLDS
      // ------------------------------------------------------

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
  // VALIDATE GREENHOUSE PROFILE
  // ==========================================================

  String? _validateProfile() {
    if (_greenhouseName.text.trim().isEmpty) {
      return 'Nama greenhouse wajib diisi.';
    }

    if (_greenhouseLocation.text.trim().isEmpty) {
      return 'Lokasi greenhouse wajib diisi.';
    }

    return null;
  }

  // ==========================================================
  // VALIDATE SENSOR THRESHOLDS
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

      if (minValue == null ||
          maxValue == null ||
          !minValue.isFinite ||
          !maxValue.isFinite) {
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
    final preferences = await SharedPreferences.getInstance();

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
    if (_saving || _loadingLocal) return;

    FocusScope.of(context).unfocus();

    // --------------------------------------------------------
    // VALIDATE GREENHOUSE PROFILE
    // --------------------------------------------------------

    final profileError = _validateProfile();

    // --------------------------------------------------------
    // VALIDATE REST API
    // --------------------------------------------------------

    final baseError = _mode == DataSourceMode.api
        ? UrlRules.validateBase(_baseUrl.text)
        : null;

    // --------------------------------------------------------
    // VALIDATE CAMERA CONFIGURATION
    // --------------------------------------------------------

    final stream = _streamUrl.text.trim();
    final socket = _socketUrl.text.trim();

    final streamError = stream.isEmpty
        ? null
        : UrlRules.validateStream(stream);

    final socketError = socket.isEmpty
        ? null
        : UrlRules.validateSocket(socket);

    // --------------------------------------------------------
    // VALIDATE SENSOR THRESHOLDS
    // --------------------------------------------------------

    final thresholdError = _validateThresholds();

    setState(() {
      _baseError = baseError;
      _streamError = streamError;
      _socketError = socketError;
      _profileError = profileError;
      _thresholdError = thresholdError;
      _saveError = null;
    });

    if (baseError != null ||
        streamError != null ||
        socketError != null ||
        profileError != null ||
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
    } catch (_) {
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
  // CLEAR FIELD ERRORS
  // ==========================================================

  void _clearProfileError() {
    if (_profileError == null) return;

    setState(() {
      _profileError = null;
    });
  }

  void _clearBaseError() {
    if (_baseError == null) return;

    setState(() {
      _baseError = null;
    });
  }

  void _clearStreamError() {
    if (_streamError == null) return;

    setState(() {
      _streamError = null;
    });
  }

  void _clearSocketError() {
    if (_socketError == null) return;

    setState(() {
      _socketError = null;
    });
  }

  void _clearThresholdError() {
    if (_thresholdError == null) return;

    setState(() {
      _thresholdError = null;
    });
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
      'Kelola profil greenhouse, sumber data, interval pembaruan, '
          'notifikasi, ambang sensor, koneksi server, dan kamera.',
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _saving || _loadingLocal ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 49),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: _saving
              ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.save_outlined,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('Simpan pengaturan'),
            ],
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          20,
          18,
          20,
          24,
        ),
        children: [
          // --------------------------------------------------
          // LOADING LOCAL PREFERENCES
          // --------------------------------------------------

          if (_loadingLocal) ...[
            const LinearProgressIndicator(
              color: AppColors.leaf,
              backgroundColor: AppColors.leafLight,
            ),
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
            index: '01',
            title: 'Profil greenhouse',
            description:
            'Informasi dasar greenhouse yang digunakan '
                'pada aplikasi monitoring.',
          ),

          const SizedBox(height: 12),

          _SettingsTextField(
            controller: _greenhouseName,
            label: 'Nama greenhouse',
            hint: 'Greenhouse Utama',
            icon: Icons.eco_outlined,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _clearProfileError(),
          ),

          const SizedBox(height: 11),

          _SettingsTextField(
            controller: _greenhouseLocation,
            label: 'Lokasi greenhouse',
            hint: 'Kebun Hidroponik A',
            icon: Icons.location_on_outlined,
            textInputAction: TextInputAction.next,
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            key: ValueKey(_timezone),
            initialValue: _timezone,
            decoration: const InputDecoration(
              labelText: 'Zona waktu profil',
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
            const SizedBox(height: 8),
            _InlineError(message: _profileError!),
          ],

          const SizedBox(height: 9),

          const _LocalStorageNote(
            text:
            'Nama, lokasi, dan zona waktu profil disimpan '
                'secara lokal pada perangkat ini.',
          ),

          const SizedBox(height: 29),

          // ==================================================
          // 2. SENSOR DATA SOURCE
          // ==================================================

          const _SheetSection(
            index: '02',
            title: 'Sumber data sensor',
            description:
            'Pilih sumber data yang digunakan untuk '
                'menampilkan kondisi greenhouse.',
          ),

          const SizedBox(height: 8),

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
                setState(() {
                  _scenario = value;
                });
              },
            )
                : _ApiSettings(
              controller: _baseUrl,
              errorText: _baseError,
              onChanged: _clearBaseError,
            ),
          ),

          const SizedBox(height: 29),

          // ==================================================
          // 3. APPLICATION DATA REFRESH INTERVAL
          // ==================================================

          const _SheetSection(
            index: '03',
            title: 'Interval pembaruan data',
            description:
            'Atur seberapa sering aplikasi meminta '
                'pembaruan data dari backend.',
          ),

          const SizedBox(height: 8),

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

          const SizedBox(height: 11),

          const _SettingsInformation(
            icon: Icons.sync_rounded,
            title: 'Pembaruan aplikasi',
            description:
            'Pengaturan ini mengatur interval polling data '
                'oleh aplikasi. Ini tidak mengubah interval '
                'sampling fisik sensor atau firmware ESP32. '
                'Penerapan polling mengikuti dukungan repository '
                'dan koneksi backend.',
          ),

          const SizedBox(height: 29),

          // ==================================================
          // 4. NOTIFICATIONS
          // ==================================================

          const _SheetSection(
            index: '04',
            title: 'Preferensi notifikasi',
            description:
            'Pilih jenis peringatan yang ingin disimpan '
                'sebagai preferensi aplikasi.',
          ),

          const SizedBox(height: 7),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: AppColors.line.withValues(alpha: 0.8),
              ),
            ),
            child: Column(
              children: [
                for (var index = 0;
                index < _defaultNotifications.length;
                index++) ...[
                  _NotificationRow(
                    title: _notificationTitles[
                    _defaultNotifications.keys.elementAt(index)]!,
                    description: _notificationDescriptions[
                    _defaultNotifications.keys.elementAt(index)]!,
                    value: _notifications[
                    _defaultNotifications.keys.elementAt(index)] ??
                        false,
                    onChanged: (value) {
                      final key =
                      _defaultNotifications.keys.elementAt(index);

                      setState(() {
                        _notifications[key] = value;
                      });
                    },
                  ),

                  if (index != _defaultNotifications.length - 1)
                    const Divider(
                      height: 1,
                      color: AppColors.line,
                    ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),

          const _LocalStorageNote(
            text:
            'Preferensi notifikasi ini disimpan secara lokal. '
                'Pengiriman push notification atau notifikasi sistem '
                'memerlukan integrasi service notifikasi.',
          ),

          const SizedBox(height: 29),

          // ==================================================
          // 5. SENSOR THRESHOLDS
          // ==================================================

          const _SheetSection(
            index: '05',
            title: 'Batas optimal sensor',
            description:
            'Masukkan nilai minimum dan maksimum untuk '
                'parameter sensor. Biarkan kedua kolom kosong '
                'jika batas belum ditentukan.',
          ),

          const SizedBox(height: 9),

          // Sensor inventory summary.
          const _SensorInventory(),

          const SizedBox(height: 12),

          if (_thresholdError != null) ...[
            NoticeBanner(
              title: 'Periksa batas sensor',
              message: _thresholdError!,
              tone: NoticeTone.error,
            ),
            const SizedBox(height: 12),
          ],

          // Threshold categories.
          const _ThresholdGroupHeading(
            title: 'Sensor DHT22',
            subtitle: '4 sensor suhu dan kelembapan',
            icon: Icons.device_thermostat_rounded,
          ),

          const SizedBox(height: 10),

          ..._thresholdDefinitions
              .where((item) => item.key.startsWith('dht'))
              .map((definition) {
            return _ThresholdEditorRow(
              definition: definition,
              minimumController:
              _minimumControllers[definition.key]!,
              maximumController:
              _maximumControllers[definition.key]!,
              onChanged: _clearThresholdError,
            );
          }),

          const SizedBox(height: 7),

          const _ThresholdGroupHeading(
            title: 'BH1750 Lux Meter',
            subtitle: 'Intensitas cahaya',
            icon: Icons.light_mode_outlined,
          ),

          const SizedBox(height: 10),

          ..._thresholdDefinitions
              .where((item) => item.key == 'lux')
              .map((definition) {
            return _ThresholdEditorRow(
              definition: definition,
              minimumController:
              _minimumControllers[definition.key]!,
              maximumController:
              _maximumControllers[definition.key]!,
              onChanged: _clearThresholdError,
            );
          }),

          const SizedBox(height: 7),

          const _ThresholdGroupHeading(
            title: 'Parameter utama',
            subtitle: 'Pemantauan kualitas air dan tangki',
            icon: Icons.water_drop_outlined,
          ),

          const SizedBox(height: 10),

          ..._thresholdDefinitions
              .where(
                (item) =>
            item.key == 'ph' ||
                item.key == 'tds' ||
                item.key == 'turbidity' ||
                item.key == 'water_level',
          )
              .map((definition) {
            return _ThresholdEditorRow(
              definition: definition,
              minimumController:
              _minimumControllers[definition.key]!,
              maximumController:
              _maximumControllers[definition.key]!,
              onChanged: _clearThresholdError,
            );
          }),

          const SizedBox(height: 11),

          const _SettingsInformation(
            icon: Icons.tune_rounded,
            title: 'Konfigurasi ambang lokal',
            description:
            'Batas sensor disimpan pada perangkat ini. '
                'Penggunaan batas untuk menentukan status sensor '
                'atau memicu alarm harus dihubungkan ke logika '
                'monitoring dan backend.',
          ),

          const SizedBox(height: 29),

          // ==================================================
          // 6. BMKG WEATHER
          // ==================================================

          const _SheetSection(
            index: '06',
            title: 'Cuaca BMKG',
            description:
            'Konfigurasi API key untuk gateway BMKG. '
                'Key bersifat opsional jika aplikasi menggunakan '
                'endpoint publik.',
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
              'Key disimpan pada konfigurasi aplikasi di perangkat ini.',
            ),
          ),

          const SizedBox(height: 10),

          const _LocalStorageNote(
            text:
            'API key tidak ditampilkan dalam teks setelah '
                'kolom disamarkan. Hindari membagikan key melalui '
                'screenshot atau pesan publik.',
          ),

          const SizedBox(height: 29),

          // ==================================================
          // 7. VISION HUB CAMERA
          // ==================================================

          const _SheetSection(
            index: '07',
            title: 'Vision Hub dan kamera',
            description:
            'Konfigurasikan sumber video MJPEG dan alamat '
                'WebSocket untuk metadata deteksi.',
          ),

          const SizedBox(height: 10),

          _SettingsTextField(
            controller: _streamUrl,
            label: 'URL stream MJPEG',
            hint: 'http://192.168.1.10:5000/video_feed',
            icon: Icons.videocam_outlined,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
            errorText: _streamError,
            helperText:
            'Contoh: http://alamat-server:5000/video_feed',
            onChanged: (_) => _clearStreamError(),
          ),

          const SizedBox(height: 13),

          _SettingsTextField(
            controller: _socketUrl,
            label: 'URL WebSocket metadata (opsional)',
            hint: 'ws://192.168.1.10:5000/detections',
            icon: Icons.hub_outlined,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            errorText: _socketError,
            helperText:
            'Digunakan untuk menerima metadata kotak dan label deteksi.',
            onChanged: (_) => _clearSocketError(),
          ),

          const SizedBox(height: 10),

          const _SettingsInformation(
            icon: Icons.visibility_outlined,
            title: 'Sumber data Vision',
            description:
            'Video berasal dari stream MJPEG server. '
                'Kotak dan label deteksi berasal dari metadata '
                'WebSocket. URL metadata boleh dikosongkan '
                'jika hanya ingin menampilkan video.',
          ),

          const SizedBox(height: 29),

          // ==================================================
          // 8. REST API CONTRACT
          // ==================================================

          const _SheetSection(
            index: '08',
            title: 'Kontrak REST API',
            description:
            'Referensi endpoint yang digunakan oleh '
                'integrasi aplikasi.',
          ),

          const SizedBox(height: 10),

          const _ApiContractCard(),

          const SizedBox(height: 18),
        ],
      ),
    );
  }
}

// ============================================================
// AVAILABLE TIMEZONES
// ============================================================

const List<String> _availableTimezones = [
  'WIB (UTC+7)',
  'WITA (UTC+8)',
  'WIT (UTC+9)',
];

// ============================================================
// SENSOR INVENTORY
// ============================================================

class _SensorInventory extends StatelessWidget {
  const _SensorInventory();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardGreen,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(9),
          bottomLeft: Radius.circular(9),
          bottomRight: Radius.circular(15),
        ),
        border: Border.all(
          color: AppColors.leaf.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.sensors_rounded,
            color: AppColors.leafDark,
            size: 19,
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '13 konfigurasi parameter',
                  style: AppType.inter(
                    11,
                    weight: 700,
                    color: AppColors.forestDeep,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  '8 pembacaan DHT22 · 1 BH1750 · 4 parameter utama',
                  style: AppType.inter(
                    9,
                    color: AppColors.mute,
                    height: 1.35,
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
// SECTION HEADER
// ============================================================

class _SheetSection extends StatelessWidget {
  const _SheetSection({
    required this.index,
    required this.title,
    required this.description,
  });

  final String index;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 29,
          height: 29,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.leafLight,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(10),
              topRight: Radius.circular(7),
              bottomLeft: Radius.circular(7),
              bottomRight: Radius.circular(10),
            ),
          ),
          child: Text(
            index,
            style: AppType.numeric(
              9,
              weight: 700,
              color: AppColors.leafDark,
            ),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppType.fraunces(
                  19,
                  weight: 600,
                  color: AppColors.ink,
                  height: 1.15,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                description,
                style: AppType.inter(
                  10.5,
                  color: AppColors.mute,
                  height: 1.45,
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
// SETTINGS TEXT FIELD
// ============================================================

class _SettingsTextField extends StatelessWidget {
  const _SettingsTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.errorText,
    this.helperText,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;

  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? errorText;
  final String? helperText;

  final bool autocorrect;
  final bool enableSuggestions;

  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(
          icon,
          size: 19,
        ),
        errorText: errorText,
        helperText: helperText,
      ),
    );
  }
}

// ============================================================
// LOCAL STORAGE NOTE
// ============================================================

class _LocalStorageNote extends StatelessWidget {
  const _LocalStorageNote({
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.storage_outlined,
            color: AppColors.mute,
            size: 15,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              text,
              style: AppType.inter(
                9.5,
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
// SETTINGS INFORMATION
// ============================================================

class _SettingsInformation extends StatelessWidget {
  const _SettingsInformation({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: AppColors.infoSoft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              size: 16,
              color: AppColors.info,
            ),
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.inter(
                    10,
                    weight: 700,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  description,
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
// INLINE ERROR
// ============================================================

class _InlineError extends StatelessWidget {
  const _InlineError({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 14,
          color: AppColors.danger,
        ),

        const SizedBox(width: 6),

        Expanded(
          child: Text(
            message,
            style: AppType.inter(
              10,
              color: AppColors.danger,
            ),
          ),
        ),
      ],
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
      padding: const EdgeInsets.only(top: 15),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardGreen,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.leaf.withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Skenario demo',
              style: AppType.inter(
                11.5,
                weight: 700,
                color: AppColors.ink,
              ),
            ),

            const SizedBox(height: 9),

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

            const SizedBox(height: 9),

            Text(
              caption,
              style: AppType.inter(
                10,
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
      padding: const EdgeInsets.only(top: 15),
      child: _SettingsTextField(
        controller: controller,
        label: 'Base URL API',
        hint: 'http://192.168.1.10:8000',
        icon: Icons.link_rounded,
        keyboardType: TextInputType.url,
        textInputAction: TextInputAction.next,
        autocorrect: false,
        enableSuggestions: false,
        errorText: errorText,
        helperText:
        'Gunakan alamat server yang dapat dijangkau '
            'dari ponsel, bukan localhost.',
        onChanged: (_) => onChanged(),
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.inter(
                    11,
                    weight: 600,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 4),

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
// THRESHOLD GROUP HEADING
// ============================================================

class _ThresholdGroupHeading extends StatelessWidget {
  const _ThresholdGroupHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardGreen,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(11),
          topRight: Radius.circular(7),
          bottomLeft: Radius.circular(7),
          bottomRight: Radius.circular(11),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 17,
            color: AppColors.leafDark,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.inter(
                    10.5,
                    weight: 700,
                    color: AppColors.forestDeep,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  subtitle,
                  style: AppType.inter(
                    8.5,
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
                    10.5,
                    weight: 600,
                    color: AppColors.ink,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.page,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  definition.unit,
                  style: AppType.inter(
                    9,
                    weight: 600,
                    color: AppColors.mute,
                  ),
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

// ============================================================
// API CONTRACT CARD
// ============================================================

class _ApiContractCard extends StatelessWidget {
  const _ApiContractCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(8),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(15),
        ),
        border: Border.all(
          color: AppColors.lineDark.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.terminal_rounded,
                size: 17,
                color: AppColors.leafLight,
              ),

              const SizedBox(width: 8),

              Text(
                'REST ENDPOINTS',
                style: AppType.inter(
                  9,
                  weight: 700,
                  color: AppColors.textOnDark.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const _EndpointLine(
            method: 'GET',
            path: '/api/state',
          ),

          const _EndpointLine(
            method: 'GET',
            path: '/api/history?range=day|week|month',
          ),

          const _EndpointLine(
            method: 'GET',
            path: '/api/weather?adm4=32.73.14.1002',
          ),

          const _EndpointLine(
            method: 'POST',
            path: '/api/actuator  { id, on }',
          ),

          const SizedBox(height: 12),

          Divider(
            height: 1,
            color: Colors.white.withValues(alpha: 0.12),
          ),

          const SizedBox(height: 10),

          Text(
            'Interval pembaruan, ambang sensor, profil, dan '
                'preferensi notifikasi saat ini disimpan lokal. '
                'Endpoint backend untuk menyinkronkan konfigurasi '
                'tersebut belum termasuk dalam kontrak REST di atas.',
            style: AppType.inter(
              9.5,
              color: AppColors.textOnDark.withValues(alpha: 0.72),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ENDPOINT LINE
// ============================================================

class _EndpointLine extends StatelessWidget {
  const _EndpointLine({
    required this.method,
    required this.path,
  });

  final String method;
  final String path;

  @override
  Widget build(BuildContext context) {
    final isPost = method == 'POST';

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 37,
            padding: const EdgeInsets.symmetric(
              vertical: 4,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isPost
                  ? AppColors.warning.withValues(alpha: 0.16)
                  : AppColors.leaf.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              method,
              style: AppType.numeric(
                8,
                weight: 700,
                color: isPost
                    ? AppColors.lime
                    : AppColors.leafLight,
              ),
            ),
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Text(
              path,
              style: AppType.inter(
                9.5,
                weight: 500,
                color: AppColors.textOnDark,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
