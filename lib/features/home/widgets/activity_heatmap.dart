import 'package:flutter/material.dart';

import '../../../core/utils/date_helper.dart';
import '../../../data/models/entry_model.dart';

class ActivityHeatmap extends StatelessWidget {
  const ActivityHeatmap({super.key, required this.entries});

  final List<EntryModel> entries;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final thisMonday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
    final start = thisMonday.subtract(const Duration(days: 7 * 11));

    final counts = <String, int>{};
    for (final e in entries) {
      final dt = e.createdAt ?? e.updatedAt;
      if (dt == null) continue;
      final key = DateHelper.dateKey(dt);
      counts[key] = (counts[key] ?? 0) + 1;
    }

    final weeks = List<Widget>.generate(12, (w) {
      final days = List<Widget>.generate(7, (d) {
        final date = start.add(Duration(days: w * 7 + d));
        final key = DateHelper.dateKey(date);
        final count = counts[key] ?? 0;
        final color = _colorForCount(scheme.primary, count);
        return Container(
          width: 12,
          height: 12,
          margin: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white.withAlpha(15)),
          ),
        );
      });
      return Column(mainAxisSize: MainAxisSize.min, children: days);
    });

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: weeks),
    );
  }

  Color _colorForCount(Color accent, int count) {
    if (count <= 0) return Colors.white.withAlpha(13);
    if (count == 1) return accent.withAlpha(56);
    if (count <= 3) return accent.withOpacity(0.42);
    return accent.withOpacity(0.72);
  }
}

