import 'dart:math';

import 'package:flutter/material.dart';

class HealthGauge extends StatelessWidget {
  const HealthGauge({super.key, required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0, 100);
    final Color c;
    if (v >= 70) {
      c = const Color(0xFF00FFA3);
    } else if (v >= 40) {
      c = const Color(0xFFF59E0B);
    } else {
      c = const Color(0xFFFF4F6B);
    }

    return CustomPaint(
      size: const Size(44, 44),
      painter: _GaugePainter(progress: v / 100.0, color: c),
      child: Center(
        child: Text(
          '$v',
          style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 11),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) / 2 - 3;
    final basePaint = Paint()
      ..color = Colors.white.withAlpha(20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final valuePaint = Paint()
      ..color = color.withOpacity(0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(Rect.fromCircle(center: center, radius: r), -pi * 0.9, pi * 1.8, false, basePaint);
    canvas.drawArc(Rect.fromCircle(center: center, radius: r), -pi * 0.9, pi * 1.8 * progress, false, valuePaint);
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

