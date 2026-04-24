import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/providers/app_providers.dart';
import '../../data/models/app_settings_model.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/mesh_background.dart';
import '../../shared/widgets/neon_button.dart';

enum UnlockMode { real, decoy }

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final ValueChanged<UnlockMode> onUnlocked;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final TextEditingController _pin = TextEditingController();
  bool _authInFlight = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final settings = ref.read(settingsControllerProvider);
    if (!settings.biometricEnabled) return;

    if (_authInFlight) return;
    setState(() {
      _authInFlight = true;
      _error = null;
    });

    final auth = LocalAuthentication();
    try {
      final available = await auth.canCheckBiometrics || await auth.isDeviceSupported();
      if (!available) {
        setState(() {
          _authInFlight = false;
          _error = 'Biometrics not available on this device.';
        });
        return;
      }

      final ok = await auth.authenticate(localizedReason: 'Unlock NEXUS');
      if (!mounted) return;
      setState(() => _authInFlight = false);
      if (ok) widget.onUnlocked(UnlockMode.real);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _authInFlight = false;
        _error = 'Unable to authenticate right now.';
      });
    }
  }

  void _tryPin() {
    final settings = ref.read(settingsControllerProvider);
    final pin = _pin.text.trim();
    if (pin.isEmpty) return;

    if (settings.stealthModeEnabled) {
      if (settings.decoyPin != null && pin == settings.decoyPin) {
        widget.onUnlocked(UnlockMode.decoy);
        return;
      }
      if (settings.secretPin != null && pin == settings.secretPin) {
        widget.onUnlocked(UnlockMode.real);
        return;
      }
      setState(() => _error = 'Incorrect PIN.');
      return;
    }

    // If stealth not enabled, any pin just fails (biometric-only mode).
    setState(() => _error = 'PIN unlock is not configured.');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsControllerProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: MeshBackground(
        amoled: settings.themeMode == AppThemeMode.amoled,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: GlassCard(
                  accent: scheme.primary,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Locked', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text(
                        'Welcome back, ${settings.userName}.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withAlpha(204)),
                      ),
                      const SizedBox(height: 16),
                      if (settings.stealthModeEnabled) ...<Widget>[
                        TextField(
                          controller: _pin,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          decoration: const InputDecoration(labelText: 'PIN'),
                          onSubmitted: (_) => _tryPin(),
                        ),
                        const SizedBox(height: 12),
                        NeonButton(
                          label: 'Unlock',
                          icon: Icons.lock_open,
                          onPressed: _tryPin,
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: NeonButton(
                              label: _authInFlight ? 'Authenticating...' : 'Use Biometrics',
                              icon: Icons.fingerprint,
                              onPressed: _authInFlight ? null : _tryBiometric,
                              accent: scheme.secondary,
                            ),
                          ),
                        ],
                      ),
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Text(_error!, style: TextStyle(color: scheme.error, fontWeight: FontWeight.w700)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
