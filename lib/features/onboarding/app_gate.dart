import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../home/decoy_shell.dart';
import '../home/nexus_shell.dart';
import 'lock_screen.dart';
import 'onboarding_flow.dart';
import 'splash_screen.dart';

class AppGate extends ConsumerStatefulWidget {
  const AppGate({super.key});

  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);

    if (!_ready) return const SplashScreen();

    if (!settings.onboardingCompleted) {
      return const OnboardingFlow();
    }

    if (settings.stealthModeEnabled || settings.biometricEnabled) {
      return LockScreen(
        onUnlocked: (mode) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => mode == UnlockMode.decoy ? const DecoyShell() : const NexusShell(),
            ),
          );
        },
      );
    }

    return const NexusShell();
  }
}

