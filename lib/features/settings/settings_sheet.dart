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
import '../../data/mqtt_service.dart';
import '../../data/settings.dart';

abstract final class _SettingsKeys {
  static const greenhouseName = 'greenhouse_profile_name';
  static const greenhouseLocation = 'greenhouse_profile_location';
  static const timezone = 'greenhouse_timezone';

  static const notifications = 'greenhouse_notifications';
  static const thresholds = 'greenhouse_sensor_thresholds';
}

class _ThresholdDefinition {
  const _ThresholdDefinition({
    required this.key,
    required this.label,
    required this.unit,
    required this.icon,
    required this.color,
    required this.soft,
  });

  final String key;
  final String label;
  final String unit;
  final IconData icon;
  final Color color;
  final Color soft;
}

// Single DHT22 (DHT_01). Stored key names stay as they were so saved
// thresholds keep loading.
const List<_ThresholdDefinition> _thresholdDefinitions = [
  _ThresholdDefinition(
    key: 'dht01_temperature',
    label: 'Suhu DHT22',
    unit: '°C',
    icon: Icons.thermostat_rounded,
    color: AppColors.temperature,
    soft: AppColors.temperatureSoft,
  ),
  _ThresholdDefinition(
    key: 'dht01_humidity',
    label: 'Kelembapan DHT22',
    unit: '%',
    icon: Icons.water_drop_outlined,
    color: AppColors.humidity,
    soft: AppColors.humiditySoft,
  ),
  _ThresholdDefinition(
    key: 'lux',
    label: 'Intensitas cahaya BH1750',
    unit: 'lux',
    icon: Icons.light_mode_rounded,
    color: AppColors.lux,
    soft: AppColors.luxSoft,
  ),
  _ThresholdDefinition(
    key: 'ph',
    label: 'pH air',
    unit: 'pH',
    icon: Icons.science_outlined,
    color: AppColors.ph,
    soft: AppColors.phSoft,
  ),
  _ThresholdDefinition(
    key: 'tds',
    label: 'Nutrisi air (TDS)',
    unit: 'ppm',
    icon: Icons.grain_rounded,
    color: AppColors.tds,
    soft: AppColors.tdsSoft,
  ),
  _ThresholdDefinition(
    key: 'turbidity',
    label: 'Kekeruhan air',
    unit: 'NTU',
    icon: Icons.blur_on_rounded,
    color: AppColors.turbidity,
    soft: AppColors.turbiditySoft,
  ),
  _ThresholdDefinition(
    key: 'water_level',
    label: 'Level tangki',
    unit: '%',
    icon: Icons.speed_rounded,
    color: AppColors.water,
    soft: AppColors.waterSoft,
  ),
];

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
  'sensor_offline': 'Peringatan ketika sensor tidak terhubung.',
  'daily_report': 'Ringkasan kondisi greenhouse setiap pukul 08.00.',
};

const List<String> _availableTimezones = [
  'WIB (UTC+7)',
  'WITA (UTC+8)',
  'WIT (UTC+9)',
];

Future<bool?> showSettingsSheet(
  BuildContext context,
  SettingsController controller,
) {
  return showAppSheet<bool>(
    context,
    builder: (_) => SettingsSheet(controller: controller),
  );
}

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.controller});

  final SettingsController controller;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late DataSourceMode _mode;
  late DemoScenario _scenario;

  late int _intervalMinutes;

  String _timezone = 'WIB (UTC+7)';

  late final TextEditingController _greenhouseName;
  late final TextEditingController _greenhouseLocation;

  late final TextEditingController _streamUrl;
  late final TextEditingController _socketUrl;
  late final TextEditingController _bmkgKey;

  late final TextEditingController _mqttHost;
  late final TextEditingController _mqttPort;
  late final TextEditingController _mqttPath;
  late final TextEditingController _mqttClientId;
  bool _mqttUseSsl = true;

  final Map<String, TextEditingController> _minimumControllers = {};
  final Map<String, TextEditingController> _maximumControllers = {};

  final Map<String, bool> _notifications = {..._defaultNotifications};

  String? _streamError;
  String? _socketError;
  String? _profileError;
  String? _thresholdError;
  String? _saveError;

  bool _saving = false;
  bool _loadingLocal = true;
  bool _bmkgKeyVisible = false;

  @override
  void initState() {
    super.initState();

    final settings = widget.controller.settings;

    _mode = settings.mode;
    _scenario = settings.demoScenario;

    _intervalMinutes = settings.sensorReadingIntervalMinutes;

    _streamUrl = TextEditingController(text: settings.visionStreamUrl);
    _socketUrl = TextEditingController(text: settings.visionSocketUrl);
    _bmkgKey = TextEditingController(text: settings.bmkgApiKey);

    _mqttHost = TextEditingController(text: settings.mqttHost);
    _mqttPort = TextEditingController(text: settings.mqttPort.toString());
    _mqttPath = TextEditingController(text: settings.mqttPath);
    _mqttClientId = TextEditingController(text: settings.mqttClientId);
    _mqttUseSsl = settings.mqttUseSsl;

    _greenhouseName = TextEditingController(text: 'Greenhouse Utama');
    _greenhouseLocation = TextEditingController(text: 'Kebun Hidroponik A');

    for (final definition in _thresholdDefinitions) {
      _minimumControllers[definition.key] = TextEditingController();
      _maximumControllers[definition.key] = TextEditingController();
    }

    _loadLocalPreferences();
  }

  Future<void> _loadLocalPreferences() async {
    try {
      final preferences = await SharedPreferences.getInstance();

      final savedName = preferences.getString(_SettingsKeys.greenhouseName);
      final savedLocation = preferences.getString(
        _SettingsKeys.greenhouseLocation,
      );
      final savedTimezone = preferences.getString(_SettingsKeys.timezone);
      final savedNotifications = preferences.getString(
        _SettingsKeys.notifications,
      );
      final savedThresholds = preferences.getString(_SettingsKeys.thresholds);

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

      if (savedThresholds != null) {
        final decoded = jsonDecode(savedThresholds);

        if (decoded is Map) {
          for (final definition in _thresholdDefinitions) {
            final value = decoded[definition.key];

            if (value is! Map) continue;

            final min = value['min'];
            final max = value['max'];

            _minimumControllers[definition.key]!.text = min?.toString() ?? '';
            _maximumControllers[definition.key]!.text = max?.toString() ?? '';
          }
        }
      }
    } catch (_) {
      // Unreadable stored data falls back to the defaults.
    }

    if (!mounted) return;

    setState(() {
      _loadingLocal = false;
    });
  }

  @override
  void dispose() {
    _greenhouseName.dispose();
    _greenhouseLocation.dispose();

    _streamUrl.dispose();
    _socketUrl.dispose();
    _bmkgKey.dispose();

    _mqttHost.dispose();
    _mqttPort.dispose();
    _mqttPath.dispose();
    _mqttClientId.dispose();

    for (final controller in _minimumControllers.values) {
      controller.dispose();
    }

    for (final controller in _maximumControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  String? _validateProfile() {
    if (_greenhouseName.text.trim().isEmpty) {
      return 'Nama greenhouse wajib diisi.';
    }

    if (_greenhouseLocation.text.trim().isEmpty) {
      return 'Lokasi greenhouse wajib diisi.';
    }

    return null;
  }

  String? _validateThresholds() {
    for (final definition in _thresholdDefinitions) {
      final minimum = _minimumControllers[definition.key]!.text.trim();
      final maximum = _maximumControllers[definition.key]!.text.trim();

      // A threshold that has not been configured yet may stay empty.
      if (minimum.isEmpty && maximum.isEmpty) {
        continue;
      }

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

    await preferences.setString(_SettingsKeys.timezone, _timezone);

    await preferences.setString(
      _SettingsKeys.notifications,
      jsonEncode(_notifications),
    );

    await preferences.setString(
      _SettingsKeys.thresholds,
      jsonEncode(thresholds),
    );
  }

  Future<void> _save() async {
    if (_saving || _loadingLocal) return;

    FocusScope.of(context).unfocus();

    final profileError = _validateProfile();

    final stream = _streamUrl.text.trim();
    final socket = _socketUrl.text.trim();

    final streamError = stream.isEmpty ? null : UrlRules.validateStream(stream);
    final socketError = socket.isEmpty ? null : UrlRules.validateSocket(socket);

    final thresholdError = _validateThresholds();

    setState(() {
      _streamError = streamError;
      _socketError = socketError;
      _profileError = profileError;
      _thresholdError = thresholdError;
      _saveError = null;
    });

    if (streamError != null ||
        socketError != null ||
        profileError != null ||
        thresholdError != null) {
      return;
    }

    setState(() {
      _saving = true;
    });

    final messenger = ScaffoldMessenger.of(context);

    final next = widget.controller.settings.copyWith(
      mode: _mode,
      demoScenario: _scenario,

      // Supabase uses the URL configured at app initialization, so the
      // legacy REST base URL is cleared in that mode.
      apiBaseUrl: _mode == DataSourceMode.api
          ? ''
          : widget.controller.settings.apiBaseUrl,

      mqttHost: _mqttHost.text.trim().isEmpty
          ? 'broker.hivemq.com'
          : _mqttHost.text.trim(),
      mqttPort: int.tryParse(_mqttPort.text.trim()) ?? 8884,
      mqttPath: _mqttPath.text.trim().isEmpty
          ? '/mqtt'
          : _mqttPath.text.trim(),
      mqttClientId: _mqttClientId.text.trim().isEmpty
          ? 'ghmonitor-test-001'
          : _mqttClientId.text.trim(),
      mqttUseSsl: _mqttUseSsl,

      visionStreamUrl: stream,
      visionSocketUrl: socket.isEmpty ? '' : UrlRules.normalizeSocket(socket),
      bmkgApiKey: _bmkgKey.text.trim(),
      sensorReadingIntervalMinutes: _intervalMinutes,
    );

    try {
      await widget.controller.save(next);
      await _saveLocalPreferences();

      if (!mounted) return;

      Navigator.of(context).pop(true);

      messenger.showSnackBar(
        const SnackBar(content: Text('Pengaturan berhasil disimpan.')),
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

  void _clearProfileError() {
    if (_profileError == null) return;

    setState(() {
      _profileError = null;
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

  List<Widget> _thresholdGroup(String title, List<String> keys) {
    final definitions = _thresholdDefinitions.where(
      (item) => keys.contains(item.key),
    );

    return [
      Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Text(
          title,
          style: AppType.inter(12, weight: 650, color: AppColors.mute),
        ),
      ),
      for (final definition in definitions) ...[
        const Divider(),
        _ThresholdRow(
          definition: definition,
          minimumController: _minimumControllers[definition.key]!,
          maximumController: _maximumControllers[definition.key]!,
          onChanged: _clearThresholdError,
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.duration(context, AppMotion.quick);
    final notificationKeys = _defaultNotifications.keys.toList();

    return AppSheetFrame(
      title: 'Pengaturan',
      subtitle:
          'Profil greenhouse, sumber data, notifikasi, batas sensor, '
          'dan koneksi.',
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _saving || _loadingLocal ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.forest,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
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
              : const Text('Simpan'),
        ),
      ),
      child: ColoredBox(
        color: AppColors.page,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text('KONFIGURASI SISTEM', style: AppType.eyebrow()),

            const SizedBox(height: 12),

            if (_loadingLocal) ...[
              const LinearProgressIndicator(
                color: AppColors.leaf,
                backgroundColor: AppColors.skeleton,
              ),
              const SizedBox(height: 12),
            ],

            if (_saveError != null) ...[
              NoticeBanner(
                title: 'Gagal menyimpan',
                message: _saveError!,
                tone: NoticeTone.error,
              ),
              const SizedBox(height: 12),
            ],

            _SectionCard(
              title: 'Profil Greenhouse',
              subtitle: 'Nama, lokasi, zona waktu, dan interval pembaruan.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SettingsTextField(
                    controller: _greenhouseName,
                    label: 'Nama greenhouse',
                    hint: 'Greenhouse Utama',
                    icon: Icons.eco_outlined,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _clearProfileError(),
                  ),

                  const SizedBox(height: 12),

                  _SettingsTextField(
                    controller: _greenhouseLocation,
                    label: 'Lokasi greenhouse',
                    hint: 'Kebun Hidroponik A',
                    icon: Icons.location_on_outlined,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _clearProfileError(),
                  ),

                  const SizedBox(height: 12),

                  DropdownButtonFormField<String>(
                    key: ValueKey(_timezone),
                    initialValue: _timezone,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Zona waktu',
                      prefixIcon: Icon(Icons.schedule_rounded, size: 19),
                    ),
                    items: [
                      for (final zone in _availableTimezones)
                        DropdownMenuItem(value: zone, child: Text(zone)),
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

                  const SizedBox(height: 16),

                  Text(
                    'Interval pembaruan data',
                    style: AppType.inter(
                      13,
                      weight: 650,
                      color: AppColors.ink,
                    ),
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

                  const SizedBox(height: 12),

                  const _Note(
                    icon: Icons.sync_rounded,
                    text:
                        'Mengatur seberapa sering aplikasi mengambil data. '
                        'Interval sampling sensor di firmware ESP32 tidak '
                        'berubah. Nama, lokasi, dan zona waktu disimpan di '
                        'perangkat ini.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: 'Sumber Data',
              subtitle: 'Pilih asal data yang ditampilkan di aplikasi.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSegmented<DataSourceMode>(
                    options: const [
                      SegmentOption(
                        DataSourceMode.demo,
                        'Demo',
                        icon: Icons.science_outlined,
                      ),
                      SegmentOption(
                        DataSourceMode.mqtt,
                        'MQTT',
                        icon: Icons.sensors_rounded,
                      ),
                      SegmentOption(
                        DataSourceMode.api,
                        'Supabase',
                        icon: Icons.cloud_outlined,
                      ),
                    ],
                    selected: _mode,
                    onChanged: (value) {
                      setState(() {
                        _mode = value;
                      });
                    },
                  ),

                  AnimatedSize(
                    duration: duration,
                    curve: AppMotion.easeOut,
                    alignment: Alignment.topCenter,
                    child: switch (_mode) {
                      DataSourceMode.demo => _DemoSettings(
                          scenario: _scenario,
                          onChanged: (value) {
                            setState(() {
                              _scenario = value;
                            });
                          },
                        ),
                      DataSourceMode.mqtt => _MqttSettings(
                          hostController: _mqttHost,
                          portController: _mqttPort,
                          pathController: _mqttPath,
                          clientIdController: _mqttClientId,
                          useSsl: _mqttUseSsl,
                          onSslChanged: (value) {
                            setState(() {
                              _mqttUseSsl = value;
                            });
                          },
                        ),
                      DataSourceMode.api => const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: _Note(
                            icon: Icons.cloud_done_outlined,
                            title: 'Terhubung ke Supabase',
                            text:
                                'Data sensor dibaca langsung dari database '
                                'Supabase. URL dan kunci koneksi sudah '
                                'diatur lewat konfigurasi aplikasi, jadi '
                                'Base URL REST tidak diperlukan.',
                          ),
                        ),
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: 'Notifikasi',
              subtitle: 'Pilih jenis peringatan yang ingin disimpan.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < notificationKeys.length; index++)
                    ...[
                      if (index != 0) const Divider(),
                      _NotificationRow(
                        title: _notificationTitles[notificationKeys[index]]!,
                        description:
                            _notificationDescriptions[notificationKeys[index]]!,
                        value: _notifications[notificationKeys[index]] ?? false,
                        onChanged: (value) {
                          setState(() {
                            _notifications[notificationKeys[index]] = value;
                          });
                        },
                      ),
                    ],

                  const SizedBox(height: 8),

                  const _Note(
                    icon: Icons.storage_outlined,
                    text:
                        'Preferensi disimpan di perangkat ini. Notifikasi '
                        'push membutuhkan layanan notifikasi terpisah.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: 'Batas Optimal Sensor',
              subtitle:
                  'Isi minimum dan maksimum tiap sensor. Kosongkan kedua '
                  'kolom jika batas belum ditentukan.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_thresholdError != null) ...[
                    NoticeBanner(
                      title: 'Periksa batas sensor',
                      message: _thresholdError!,
                      tone: NoticeTone.error,
                    ),
                    const SizedBox(height: 8),
                  ],

                  ..._thresholdGroup('Udara greenhouse', [
                    'dht01_temperature',
                    'dht01_humidity',
                  ]),

                  const SizedBox(height: 8),

                  ..._thresholdGroup('Cahaya', ['lux']),

                  const SizedBox(height: 8),

                  ..._thresholdGroup('Air dan tangki', [
                    'ph',
                    'tds',
                    'turbidity',
                    'water_level',
                  ]),

                  const SizedBox(height: 12),

                  const _Note(
                    icon: Icons.tune_rounded,
                    text:
                        'Batas disimpan di perangkat ini. Status sensor dan '
                        'alarm memakai batas ini setelah dihubungkan ke '
                        'logika monitoring dan backend.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: 'Cuaca BMKG',
              subtitle: 'API key opsional untuk gateway BMKG.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                      prefixIcon: const Icon(Icons.key_rounded, size: 20),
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
                          'Key disimpan di konfigurasi aplikasi pada '
                          'perangkat ini.',
                    ),
                  ),

                  const SizedBox(height: 12),

                  const _Note(
                    icon: Icons.lock_outline_rounded,
                    text:
                        'Jangan bagikan key lewat screenshot atau pesan '
                        'publik.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _SectionCard(
              title: 'Vision Hub dan Kamera',
              subtitle: 'Sumber video MJPEG dan WebSocket metadata deteksi.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                    helperText: 'Contoh: http://alamat-server:5000/video_feed',
                    onChanged: (_) => _clearStreamError(),
                  ),

                  const SizedBox(height: 12),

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
                        'Dipakai untuk menerima kotak dan label deteksi.',
                    onChanged: (_) => _clearSocketError(),
                  ),

                  const SizedBox(height: 12),

                  const _Note(
                    icon: Icons.visibility_outlined,
                    text:
                        'Video berasal dari stream MJPEG. Kotak dan label '
                        'deteksi berasal dari WebSocket. Kosongkan URL '
                        'WebSocket jika hanya ingin menampilkan video.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            const _SectionCard(
              title: 'Database Supabase',
              subtitle: 'Tabel yang dibaca aplikasi.',
              child: _SupabaseInfoCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppType.heading(16)),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: AppType.caption(size: 12.5)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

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
        prefixIcon: Icon(icon, size: 19),
        errorText: errorText,
        helperText: helperText,
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.title});

  final IconData icon;
  final String text;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.mute),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: AppType.inter(
                      13,
                      weight: 650,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(
                  text,
                  style: AppType.inter(
                    12,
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

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.error_outline_rounded,
            size: 15,
            color: AppColors.danger,
          ),
        ),

        const SizedBox(width: 6),

        Expanded(
          child: Text(
            message,
            style: AppType.inter(12, color: AppColors.danger),
          ),
        ),
      ],
    );
  }
}

class _DemoSettings extends StatelessWidget {
  const _DemoSettings({required this.scenario, required this.onChanged});

  final DemoScenario scenario;
  final ValueChanged<DemoScenario> onChanged;

  @override
  Widget build(BuildContext context) {
    final caption = switch (scenario) {
      DemoScenario.healthy => 'Semua sensor dalam batas normal.',
      DemoScenario.warning =>
        'Beberapa sensor di luar batas untuk menguji peringatan.',
      DemoScenario.stale =>
        'Pembacaan terakhir dimundurkan 22 menit untuk '
            'menguji status data basi.',
    };

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.page,
          borderRadius: BorderRadius.circular(AppRadius.inner),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Skenario demo',
              style: AppType.inter(13, weight: 650, color: AppColors.ink),
            ),

            const SizedBox(height: 10),

            AppSegmented<DemoScenario>(
              compact: true,
              options: const [
                SegmentOption(DemoScenario.healthy, 'Normal'),
                SegmentOption(DemoScenario.warning, 'Waspada'),
                SegmentOption(DemoScenario.stale, 'Data basi'),
              ],
              selected: scenario,
              onChanged: onChanged,
            ),

            const SizedBox(height: 10),

            Text(
              caption,
              style: AppType.inter(12, color: AppColors.mute, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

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
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppType.inter(
                      13.5,
                      weight: 600,
                      color: AppColors.ink,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    description,
                    style: AppType.inter(
                      12,
                      color: AppColors.mute,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            Switch.adaptive(
              value: value,
              activeTrackColor: AppColors.forest,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

enum _RangeState { unset, valid, invalid }

_RangeState _rangeStateOf(String minimum, String maximum) {
  final min = minimum.trim();
  final max = maximum.trim();

  if (min.isEmpty && max.isEmpty) return _RangeState.unset;
  if (min.isEmpty || max.isEmpty) return _RangeState.invalid;

  final minValue = double.tryParse(min);
  final maxValue = double.tryParse(max);

  if (minValue == null ||
      maxValue == null ||
      !minValue.isFinite ||
      !maxValue.isFinite ||
      minValue > maxValue) {
    return _RangeState.invalid;
  }

  return _RangeState.valid;
}

class _ThresholdRow extends StatelessWidget {
  const _ThresholdRow({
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: definition.soft,
                  borderRadius: BorderRadius.circular(AppRadius.inner),
                ),
                child: Icon(definition.icon, size: 17, color: definition.color),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      definition.label,
                      style: AppType.inter(
                        13.5,
                        weight: 600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Satuan: ${definition.unit}',
                      style: AppType.inter(12, color: AppColors.mute),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              ListenableBuilder(
                listenable: Listenable.merge([
                  minimumController,
                  maximumController,
                ]),
                builder: (context, _) {
                  return _StatusBadge(
                    state: _rangeStateOf(
                      minimumController.text,
                      maximumController.text,
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _RangeField(
                  label: 'Minimum',
                  semanticLabel: 'Minimum ${definition.label}',
                  unit: definition.unit,
                  controller: minimumController,
                  onChanged: onChanged,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _RangeField(
                  label: 'Maksimum',
                  semanticLabel: 'Maksimum ${definition.label}',
                  unit: definition.unit,
                  controller: maximumController,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RangeField extends StatelessWidget {
  const _RangeField({
    required this.label,
    required this.semanticLabel,
    required this.unit,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final String semanticLabel;
  final String unit;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: AppType.inter(12, weight: 600, color: AppColors.mute),
          ),
        ),

        const SizedBox(height: 6),

        Semantics(
          label: semanticLabel,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: false,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => onChanged(),
            style: AppType.numeric(14, weight: 600),
            decoration: InputDecoration(
              suffixText: unit,
              suffixStyle: AppType.inter(12, color: AppColors.mute),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 15,
              ),
              fillColor: AppColors.page,
              border: border(AppColors.line),
              enabledBorder: border(AppColors.line),
              focusedBorder: border(AppColors.forest, 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.state});

  final _RangeState state;

  @override
  Widget build(BuildContext context) {
    final (label, foreground, background, border, dot) = switch (state) {
      _RangeState.unset => (
        'Belum diatur',
        AppColors.mute,
        AppColors.skeleton,
        AppColors.skeleton,
        AppColors.subtle,
      ),
      _RangeState.valid => (
        'Valid',
        AppColors.leafDark,
        AppColors.successSoft,
        AppColors.successSoft,
        AppColors.success,
      ),
      _RangeState.invalid => (
        'Periksa',
        AppColors.danger,
        AppColors.card,
        AppColors.danger,
        AppColors.danger,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppType.inter(11.5, weight: 650, color: foreground),
          ),
        ],
      ),
    );
  }
}

class _SupabaseInfoCard extends StatelessWidget {
  const _SupabaseInfoCard();

  static const _tables = [
    ('dht_nodes', 'Node DHT22 (DHT_01)'),
    ('dht_readings', 'Riwayat suhu dan kelembapan'),
    ('water_sensor_readings', 'Pembacaan kualitas air'),
    ('actuators', 'Status aktuator'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        border: Border.all(color: AppColors.lineDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final table in _tables)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.table_chart_outlined,
                      size: 15,
                      color: AppColors.leafLight,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          table.$1,
                          style: AppType.inter(
                            13,
                            weight: 600,
                            color: AppColors.textOnDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          table.$2,
                          style: AppType.inter(
                            12,
                            color: AppColors.textOnDark.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          Divider(color: AppColors.lineDark.withValues(alpha: 0.7)),

          const SizedBox(height: 10),

          Text(
            'Pembacaan database memakai koneksi Supabase yang dibuat saat '
            'aplikasi dijalankan. Kontrol aktuator belum diaktifkan dan akan '
            'memakai backend perintah yang aman pada tahap berikutnya.',
            style: AppType.inter(
              12,
              color: AppColors.textOnDark.withValues(alpha: 0.78),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}


class _MqttSettings extends StatelessWidget {
  const _MqttSettings({
    required this.hostController,
    required this.portController,
    required this.pathController,
    required this.clientIdController,
    required this.useSsl,
    required this.onSslChanged,
  });

  final TextEditingController hostController;
  final TextEditingController portController;
  final TextEditingController pathController;
  final TextEditingController clientIdController;
  final bool useSsl;
  final ValueChanged<bool> onSslChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: hostController,
            decoration: const InputDecoration(
              labelText: 'Host Broker MQTT',
              hintText: 'broker.hivemq.com',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: portController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Port WebSocket',
                    hintText: '8884',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: pathController,
                  decoration: const InputDecoration(
                    labelText: 'Path',
                    hintText: '/mqtt',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: clientIdController,
            decoration: const InputDecoration(
              labelText: 'Client ID (prefix)',
              hintText: 'ghmonitor-test-001',
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.page,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WebSocket TLS / SSL (wss://)',
                        style: AppType.inter(
                          12.5,
                          weight: 600,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        'Keep alive 60 dtk · Clean session aktif',
                        style: AppType.caption(size: 11),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: useSsl,
                  onChanged: onSslChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.leafLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.sage),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Topic aktif (${MqttTopics.all.length} topic)',
                  style: AppType.inter(
                    12,
                    weight: 700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  MqttTopics.all.join('\n'),
                  style: AppType.inter(
                    11,
                    color: AppColors.forestDeep,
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
