import 'dart:math';

import 'package:flutter/material.dart';

class ParticleField extends StatefulWidget {
  const ParticleField({super.key});

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<ParticleField> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
    final rand = Random(7);
    _particles = List<_Particle>.generate(120, (i) {
      return _Particle(
        x: rand.nextDouble(),
        y: rand.nextDouble(),
        r: 0.6 + rand.nextDouble() * 1.8,
        o: 0.08 + rand.nextDouble() * 0.14,
        s: 0.2 + rand.nextDouble() * 0.8,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _ParticlePainter(t: _controller.value, particles: _particles),
        );
      },
    );
  }
}

class _Particle {
  const _Particle({required this.x, required this.y, required this.r, required this.o, required this.s});

  final double x;
  final double y;
  final double r;
  final double o;
  final double s;
}

class _ParticlePainter extends CustomPainter {
  const _ParticlePainter({required this.t, required this.particles});

  final double t;
  final List<_Particle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white;
    for (final particle in particles) {
      final dx = (particle.x + (t * 0.08 * particle.s)) % 1.0;
      final dy = (particle.y + (t * 0.05 * particle.s)) % 1.0;
      p.color = Colors.white.withOpacity(particle.o);
      canvas.drawCircle(Offset(dx * size.width, dy * size.height), particle.r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => oldDelegate.t != t;
}

