import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'data/models/app_settings_model.dart';
import 'features/onboarding/app_gate.dart';
import 'shared/services/app_bootstrap.dart';
import 'shared/services/app_navigator.dart';

Future<void> main() async {
  final bootstrap = await AppBootstrap.bootstrap();
  runApp(
    ProviderScope(
      overrides: <Override>[
        initialSettingsProvider.overrideWithValue(bootstrap.settings),
      ],
      child: const NexusApp(),
    ),
  );
}

class NexusApp extends ConsumerWidget {
  const NexusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    return MaterialApp(
      navigatorKey: AppNavigator.key,
      debugShowCheckedModeBanner: false,
      title: 'NEXUS',
      theme: AppTheme.build(settings.copyWith(themeMode: AppThemeMode.light)),
      darkTheme: AppTheme.build(settings.copyWith(themeMode: settings.themeMode == AppThemeMode.light ? AppThemeMode.dark : settings.themeMode)),
      themeMode: settings.materialThemeMode,
      locale: settings.locale,
      supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AppGate(),
    );
  }
}
