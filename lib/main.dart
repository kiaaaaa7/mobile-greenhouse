import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data/settings.dart';

const String _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
);

const String _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Memastikan konfigurasi Supabase tersedia.
  if (_supabaseUrl.isEmpty || _supabasePublishableKey.isEmpty) {
    throw StateError(
      'Konfigurasi Supabase belum tersedia. '
          'Jalankan aplikasi dengan --dart-define-from-file=supabase_config.json',
    );
  }

  // Inisialisasi Supabase.
  await Supabase.initialize(
    url: _supabaseUrl,
    publishableKey: _supabasePublishableKey,
  );

  debugPrint('================================');
  debugPrint('GREENTEA SUPABASE INITIALIZED');
  debugPrint('================================');

  // Inisialisasi format tanggal Indonesia.
  await initializeDateFormatting('id_ID', null);

  // Pengujian koneksi database.
  await testSupabaseConnection();

  // Memuat pengaturan aplikasi yang sudah ada.
  final settings = await SettingsStore().load();

  // Menjalankan aplikasi GREENTEA.
  runApp(
    GreenhouseApp(
      initialSettings: settings,
    ),
  );
}

/// Menguji koneksi Flutter ke tabel Supabase.
Future<void> testSupabaseConnection() async {
  debugPrint('');
  debugPrint('===== SUPABASE CONNECTION TEST =====');

  try {
    final response = await Supabase.instance.client
        .from('connection_test')
        .select('id, status, message')
        .limit(1);

    if (response.isEmpty) {
      debugPrint('SUPABASE CONNECTED');
      debugPrint('Database berhasil diakses.');
      debugPrint('Tetapi tabel connection_test kosong.');
    } else {
      debugPrint('SUPABASE CONNECTION: SUCCESS');
      debugPrint('DATA BERHASIL DIBACA:');
      debugPrint(response.first.toString());
    }
  } catch (error, stackTrace) {
    debugPrint('SUPABASE CONNECTION: FAILED');
    debugPrint('ERROR: $error');
    debugPrint('STACK TRACE: $stackTrace');
  }

  debugPrint('===== END CONNECTION TEST =====');
  debugPrint('');
}
