import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../data/models/app_settings_model.dart';
import '../../shared/widgets/mesh_background.dart';
import '../../shared/widgets/empty_state.dart';

class DecoyShell extends ConsumerWidget {
  const DecoyShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    return Scaffold(
      body: MeshBackground(
        amoled: settings.themeMode == AppThemeMode.amoled,
        child: const SafeArea(
          child: EmptyState(
            title: 'No Content',
            message: 'This is a decoy workspace. Unlock with your secret PIN or biometrics to access NEXUS.',
            icon: Icons.inbox,
          ),
        ),
      ),
    );
  }
}
