import 'package:flutter/material.dart';

class NexusNavItem {
  const NexusNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class NexusBottomNav extends StatelessWidget {
  const NexusBottomNav({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });

  final List<NexusNavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = Colors.white.withAlpha(15);
    final stroke = scheme.primary.withAlpha(64);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final itemW = w / items.length;
            final left = itemW * index + 6;
            return Container(
              height: 66,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: stroke),
              ),
              child: Stack(
                children: <Widget>[
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    left: left,
                    top: 8,
                    child: Container(
                      width: itemW - 12,
                      height: 50,
                      decoration: BoxDecoration(
                        color: scheme.primary.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: scheme.primary.withAlpha(64),
                            blurRadius: 18,
                            spreadRadius: 1,
                            offset: const Offset(0, 10),
                          ),
                        ],
                        border: Border.all(color: scheme.primary.withAlpha(89)),
                      ),
                    ),
                  ),
                  Row(
                    children: List<Widget>.generate(items.length, (i) {
                      final selected = i == index;
                      final item = items[i];
                      final color = selected ? scheme.primary : Colors.white.withOpacity(0.72);
                      return Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: () => onTap(i),
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 160),
                            scale: selected ? 1.0 : 0.98,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Icon(item.icon, color: color),
                                const SizedBox(height: 4),
                                Text(
                                  item.label,
                                  style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

