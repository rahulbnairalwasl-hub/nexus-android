import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/animations/particle_field.dart';
import '../../shared/widgets/mesh_background.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MeshBackground(
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Opacity(
                opacity: 0.22,
                child: Lottie.asset('assets/lottie/nexus_particles.json', fit: BoxFit.cover),
              ),
            ),
            const Positioned.fill(child: ParticleField()),
            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = Curves.easeOutBack.transform(_controller.value);
                  return Transform.scale(
                    scale: 0.86 + 0.14 * t,
                    child: Opacity(
                      opacity: _controller.value,
                      child: _Logo(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.primary.withAlpha(89)),
        color: Colors.white.withAlpha(13),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.electricCyan.withAlpha(56),
            blurRadius: 26,
            spreadRadius: 2,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('NEXUS', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(
            'The Intelligent Field Diary',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withAlpha(191)),
          ),
        ],
      ),
    );
  }
}
