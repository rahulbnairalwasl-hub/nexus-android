import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/providers/app_providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/mesh_background.dart';
import '../../shared/widgets/neon_button.dart';
import '../home/nexus_shell.dart';

class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  final PageController _pages = PageController();
  final TextEditingController _name = TextEditingController();

  int _step = 0;
  String _profession = 'Salesperson';
  bool _biometric = false;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_step < 2) {
      setState(() => _step++);
      await _pages.animateToPage(_step, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    final settings = ref.read(settingsControllerProvider);
    final settingsCtrl = ref.read(settingsControllerProvider.notifier);
    final sectionsCtrl = ref.read(sectionsControllerProvider.notifier);

    final name = _name.text.trim().isEmpty ? settings.userName : _name.text.trim();
    await settingsCtrl.update(
      settings.copyWith(
        userName: name,
        profession: _profession,
        biometricEnabled: _biometric,
        onboardingCompleted: true,
      ),
    );

    await sectionsCtrl.seedIfEmpty(_profession);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const NexusShell()));
  }

  Future<void> _requestPermissions() async {
    await Permission.notification.request();
    await Permission.microphone.request();
    await Permission.camera.request();
    await Permission.locationWhenInUse.request();
  }

  Future<void> _tryEnableBiometric(bool value) async {
    if (!value) {
      setState(() => _biometric = false);
      return;
    }

    final auth = LocalAuthentication();
    try {
      final available = await auth.canCheckBiometrics || await auth.isDeviceSupported();
      if (!available) {
        setState(() => _biometric = false);
        return;
      }
      final did = await auth.authenticate(localizedReason: 'Enable biometric protection for NEXUS.');
      if (!mounted) return;
      setState(() => _biometric = did);
    } catch (_) {
      setState(() => _biometric = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: MeshBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                child: Row(
                  children: <Widget>[
                    Text('Welcome to NEXUS', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                    const Spacer(),
                    Text('${_step + 1}/3', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    _StepProfile(
                      name: _name,
                      profession: _profession,
                      onProfession: (p) => setState(() => _profession = p),
                    ),
                    _StepTemplates(profession: _profession),
                    _StepSecurity(
                      biometricEnabled: _biometric,
                      onToggleBiometric: _tryEnableBiometric,
                      onRequestPermissions: _requestPermissions,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: NeonButton(
                  label: _step < 2 ? 'Continue' : 'Enter NEXUS',
                  icon: _step < 2 ? Icons.arrow_forward : Icons.rocket_launch,
                  accent: scheme.primary,
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepProfile extends StatelessWidget {
  const _StepProfile({required this.name, required this.profession, required this.onProfession});

  final TextEditingController name;
  final String profession;
  final ValueChanged<String> onProfession;

  @override
  Widget build(BuildContext context) {
    final choices = const <String>['Salesperson', 'Field Agent', 'Consultant', 'Custom'];
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        GlassCard(
          accent: scheme.secondary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Your Identity', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name', hintText: 'e.g., Ahmed'),
              ),
              const SizedBox(height: 14),
              Text('Profession', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: choices.map((c) {
                  final selected = c == profession;
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onProfession(c),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: selected ? scheme.primary.withAlpha(46) : Colors.white.withAlpha(10),
                        border: Border.all(color: (selected ? scheme.primary : Colors.white).withOpacity(selected ? 0.45 : 0.12)),
                      ),
                      child: Text(c, style: TextStyle(color: selected ? scheme.primary : Colors.white.withAlpha(204), fontWeight: FontWeight.w800)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          accent: scheme.primary,
          child: Text(
            'NEXUS will generate starter sections based on your profession, but everything stays fully customizable.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _StepTemplates extends ConsumerWidget {
  const _StepTemplates({required this.profession});

  final String profession;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        GlassCard(
          accent: scheme.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Starter Templates', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(
                'Profession: $profession',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withAlpha(204)),
              ),
              const SizedBox(height: 12),
              Text(
                'On the next step, we’ll request permissions and optional biometrics. After entering the app, use “The Architect” to design custom columns and workflows.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          accent: scheme.secondary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Tip', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(
                'Use global tags like “Follow Up”, “VIP”, “Closed Deal” for fast filtering across every section.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepSecurity extends StatelessWidget {
  const _StepSecurity({
    required this.biometricEnabled,
    required this.onToggleBiometric,
    required this.onRequestPermissions,
  });

  final bool biometricEnabled;
  final ValueChanged<bool> onToggleBiometric;
  final Future<void> Function() onRequestPermissions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        GlassCard(
          accent: scheme.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Security & Permissions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                value: biometricEnabled,
                onChanged: onToggleBiometric,
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable Biometric Lock'),
                subtitle: Text('Fingerprint / Face unlock when opening NEXUS', style: TextStyle(color: Colors.white.withAlpha(179))),
              ),
              const SizedBox(height: 8),
              NeonButton(
                fullWidth: false,
                label: 'Request Permissions',
                icon: Icons.admin_panel_settings,
                accent: scheme.secondary,
                onPressed: () => onRequestPermissions(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          accent: scheme.secondary,
          child: Text(
            'NEXUS is offline-first: your data stays on-device. AI features are optional and gracefully degrade if Gemini is unavailable.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

