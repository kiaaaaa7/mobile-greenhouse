import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_shell.dart';
import 'core/theme/app_theme.dart';
import 'data/settings.dart';
import 'state/greenhouse_state.dart';

class GreenhouseApp extends StatefulWidget {
  const GreenhouseApp({super.key, required this.initialSettings});

  final AppSettings initialSettings;

  @override
  State<GreenhouseApp> createState() => _GreenhouseAppState();
}

class _GreenhouseAppState extends State<GreenhouseApp> {
  late final SettingsController _settings;
  late final GreenhouseState _state;

  @override
  void initState() {
    super.initState();
    _settings = SettingsController(initial: widget.initialSettings);
    _state = GreenhouseState(settings: _settings);
    unawaited(_state.init());
  }

  @override
  void dispose() {
    _state.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'I-WILL Greenhouse',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AppShell(settings: _settings, state: _state),
    );
  }
}
