import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class MeshBackground extends StatefulWidget {
  const MeshBackground({
    super.key,
    required this.child,
    this.animate = true,
    this.amoled = false,
  });

  final Widget child;
  final bool animate;
  final bool amoled;

  @override
  State<MeshBackground> createState() => _MeshBackgroundState();
}

class _MeshBackgroundState extends State<MeshBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 14));
    if (widget.animate) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant MeshBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      if (widget.animate) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.amoled ? Colors.black : AppColors.deepSpace;

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _MeshPainter(
                  t: widget.animate ? _controller.value : 0.35,
                  base: base,
                ),
              );
            },
          ),
        ),
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(color: Colors.transparent),
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _MeshPainter extends CustomPainter {
  _MeshPainter({required this.t, required this.base});

  final double t;
  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bg = Paint()..color = base;
    canvas.drawRect(rect, bg);

    final cx = size.width * (0.35 + 0.12 * sin(t * pi * 2));
    final cy = size.height * (0.25 + 0.10 * cos(t * pi * 2));
    final cx2 = size.width * (0.75 + 0.10 * cos(t * pi * 2));
    final cy2 = size.height * (0.70 + 0.12 * sin(t * pi * 2));
    final cx3 = size.width * (0.15 + 0.12 * cos(t * pi * 2));
    final cy3 = size.height * (0.85 + 0.08 * sin(t * pi * 2));

    _blob(canvas, rect, Offset(cx, cy), AppColors.electricCyan.withAlpha(46), 0.9);
    _blob(canvas, rect, Offset(cx2, cy2), AppColors.vividViolet.withOpacity(0.16), 1.1);
    _blob(canvas, rect, Offset(cx3, cy3), AppColors.neonCoral.withAlpha(31), 1.0);
  }

  void _blob(Canvas canvas, Rect rect, Offset center, Color color, double radiusFactor) {
    final r = max(rect.width, rect.height) * 0.55 * radiusFactor;
    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (center.dx / rect.width) * 2 - 1,
          (center.dy / rect.height) * 2 - 1,
        ),
        radius: 0.9,
        colors: <Color>[color, Colors.transparent],
        stops: const <double>[0, 1],
      ).createShader(rect)
      ..blendMode = BlendMode.screen;

    canvas.drawCircle(center, r, paint);
  }

  @override
  bool shouldRepaint(covariant _MeshPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.base != base;
  }
}

