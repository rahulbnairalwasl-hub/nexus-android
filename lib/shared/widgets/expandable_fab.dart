import 'dart:math';

import 'package:flutter/material.dart';

class ExpandableFabAction {
  const ExpandableFabAction({required this.icon, required this.label, required this.onTap, this.color});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
}

class ExpandableFab extends StatefulWidget {
  const ExpandableFab({
    super.key,
    required this.actions,
    this.distance = 160,
  });

  final List<ExpandableFabAction> actions;
  final double distance;

  @override
  State<ExpandableFab> createState() => _ExpandableFabState();
}

class _ExpandableFabState extends State<ExpandableFab> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  bool _open = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    if (_open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.expand(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: <Widget>[
          IgnorePointer(
            ignoring: !_open,
            child: AnimatedOpacity(
              opacity: _open ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: GestureDetector(
                onTap: _toggle,
                child: Container(color: Colors.black.withAlpha(89)),
              ),
            ),
          ),
          ..._buildExpandingActions(scheme),
          Padding(
            padding: const EdgeInsets.all(18),
            child: FloatingActionButton(
              backgroundColor: scheme.primary.withAlpha(46),
              foregroundColor: scheme.primary,
              elevation: 0,
              onPressed: _toggle,
              child: AnimatedRotation(
                turns: _open ? 0.125 : 0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: const Icon(Icons.add, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildExpandingActions(ColorScheme scheme) {
    final count = widget.actions.length;
    if (count == 0) return <Widget>[];

    // Fan out into the upper-left quadrant from the bottom-right FAB.
    final step = (pi / 2) / (count + 1);
    return List<Widget>.generate(count, (i) {
      final angle = step * (i + 1);
      final offset = Offset.fromDirection(angle, widget.distance);
      return AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOutCubic.transform(_controller.value);
          return Positioned(
            right: 18 + offset.dx * t,
            bottom: 18 + offset.dy * t,
            child: Transform.scale(scale: t, child: child),
          );
        },
        child: _FabActionChip(action: widget.actions[i], scheme: scheme, close: _toggle),
      );
    });
  }
}

class _FabActionChip extends StatelessWidget {
  const _FabActionChip({required this.action, required this.scheme, required this.close});

  final ExpandableFabAction action;
  final ColorScheme scheme;
  final VoidCallback close;

  @override
  Widget build(BuildContext context) {
    final c = action.color ?? scheme.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          close();
          action.onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: c.withOpacity(0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.withAlpha(102)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: c.withAlpha(56),
                blurRadius: 18,
                spreadRadius: 1,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(action.icon, size: 18, color: c),
              const SizedBox(width: 10),
              Text(action.label, style: TextStyle(color: c, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}
