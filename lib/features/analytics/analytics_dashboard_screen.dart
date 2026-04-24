import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';

class AnalyticsDashboardScreen extends ConsumerWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(entriesControllerProvider).valueOrNull ?? <EntryModel>[];
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final reminders = ref.watch(remindersControllerProvider).valueOrNull ?? <ReminderModel>[];

    if (entries.isEmpty && reminders.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: EmptyState(
            title: 'No Data Yet',
            message: 'Create entries and reminders to unlock analytics.',
            icon: Icons.analytics_outlined,
          ),
        ),
      );
    }

    final now = DateTime.now();
    final start30 = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 29));
    final dailyCounts = <String, int>{};
    for (var i = 0; i < 30; i++) {
      dailyCounts[DateHelper.dateKey(start30.add(Duration(days: i)))] = 0;
    }
    for (final e in entries) {
      final dt = e.createdAt ?? e.updatedAt;
      if (dt == null) continue;
      if (dt.isBefore(start30)) continue;
      final key = DateHelper.dateKey(dt);
      dailyCounts[key] = (dailyCounts[key] ?? 0) + 1;
    }

    final bySection = <String, int>{};
    for (final s in sections) {
      bySection[s.id] = 0;
    }
    for (final e in entries) {
      bySection[e.sectionId] = (bySection[e.sectionId] ?? 0) + 1;
    }

    final completed = reminders.where((r) => r.completed).length;
    final total = reminders.length;
    final completionRate = total == 0 ? 0.0 : completed / total;

    final highlighted = entries.where((e) => e.isHighlightActive).toList();
    final vipCount = highlighted.where((e) => e.highlightType == HighlightType.vip).length;

    final lastWeekStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 7));
    final prevWeekStart = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 14));
    final lastWeek = entries.where((e) => (e.createdAt ?? DateTime(1970)).isAfter(lastWeekStart)).length;
    final prevWeek = entries.where((e) {
      final dt = e.createdAt ?? DateTime(1970);
      return dt.isAfter(prevWeekStart) && dt.isBefore(lastWeekStart);
    }).length;
    final trend = lastWeek.compareTo(prevWeek);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('The Oracle')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: AppColors.electricCyan,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Activity (30 days)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SizedBox(height: 180, child: _ActivityBarChart(dailyCounts: dailyCounts)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.vividViolet,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Section Breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SizedBox(height: 190, child: _SectionDonut(sections: sections, counts: bySection)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.neonCoral,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Reminder Completion', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text('${(completionRate * 100).round()}% complete', style: TextStyle(color: Colors.white.withAlpha(204), fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('$completed / $total reminders', style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 110,
                  height: 110,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 0,
                      centerSpaceRadius: 34,
                      sections: <PieChartSectionData>[
                        PieChartSectionData(value: completionRate * 100, color: AppColors.success, radius: 18, showTitle: false),
                        PieChartSectionData(value: max(0, (1 - completionRate) * 100), color: Colors.white.withOpacity(0.07), radius: 18, showTitle: false),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.amberVip,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Highlights', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _StatLine(label: 'Highlighted entries', value: '${highlighted.length}'),
                _StatLine(label: 'VIP entries', value: '$vipCount'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.success,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Growth Trend', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _StatLine(label: 'This week', value: '$lastWeek'),
                _StatLine(label: 'Previous week', value: '$prevWeek'),
                const SizedBox(height: 6),
                Text(
                  trend > 0 ? 'Increasing' : trend < 0 ? 'Decreasing' : 'Flat',
                  style: TextStyle(color: Colors.white.withOpacity(0.78), fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w800))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _ActivityBarChart extends StatelessWidget {
  const _ActivityBarChart({required this.dailyCounts});

  final Map<String, int> dailyCounts;

  @override
  Widget build(BuildContext context) {
    final keys = dailyCounts.keys.toList()..sort();
    final values = keys.map((k) => dailyCounts[k] ?? 0).toList();
    final maxY = max(4, values.fold<int>(0, (p, c) => max(p, c))).toDouble();
    final scheme = Theme.of(context).colorScheme;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: 2),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 7,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= keys.length) return const SizedBox.shrink();
                final label = keys[i].substring(5);
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(label, style: TextStyle(color: Colors.white.withAlpha(140), fontSize: 10, fontWeight: FontWeight.w700)),
                );
              },
            ),
          ),
        ),
        barGroups: List<BarChartGroupData>.generate(values.length, (i) {
          final v = values[i].toDouble();
          return BarChartGroupData(
            x: i,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: v,
                width: 6,
                borderRadius: BorderRadius.circular(6),
                color: scheme.primary.withOpacity(0.72),
                backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxY, color: Colors.white.withAlpha(10)),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _SectionDonut extends StatelessWidget {
  const _SectionDonut({required this.sections, required this.counts});

  final List<SectionModel> sections;
  final Map<String, int> counts;

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (p, c) => p + c);
    if (total == 0 || sections.isEmpty) {
      return Text('No entries yet.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700));
    }

    final sectionsData = <PieChartSectionData>[];
    for (final s in sections) {
      final v = counts[s.id] ?? 0;
      if (v <= 0) continue;
      sectionsData.add(PieChartSectionData(value: v.toDouble(), color: s.color.withAlpha(217), radius: 22, showTitle: false));
    }

    return Row(
      children: <Widget>[
        SizedBox(
          width: 180,
          height: 180,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 48,
              sections: sectionsData,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: sections.where((s) => (counts[s.id] ?? 0) > 0).take(6).map((s) {
              final v = counts[s.id] ?? 0;
              final pct = ((v / total) * 100).round();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: <Widget>[
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: s.color.withAlpha(217), shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900))),
                    Text('$pct%', style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w900)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

