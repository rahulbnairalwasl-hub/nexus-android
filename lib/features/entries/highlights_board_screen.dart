import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';
import '../sections/section_detail_screen.dart';
import 'entry_editor_screen.dart';

class HighlightsBoardScreen extends ConsumerWidget {
  const HighlightsBoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(entriesControllerProvider).valueOrNull ?? <EntryModel>[];
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final sectionById = <String, SectionModel>{for (final s in sections) s.id: s};

    final highlighted = entries.where((e) => e.isHighlightActive).toList();
    highlighted.sort((a, b) => (b.updatedAt ?? b.createdAt ?? DateTime(1970)).compareTo(a.updatedAt ?? a.createdAt ?? DateTime(1970)));

    final groups = <HighlightType, List<EntryModel>>{};
    for (final e in highlighted) {
      final t = e.highlightType ?? HighlightType.star;
      groups.putIfAbsent(t, () => <EntryModel>[]).add(e);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('The Spotlight')),
      body: highlighted.isEmpty
          ? const EmptyState(
              title: 'No Highlights Yet',
              message: 'Highlight key entries to pin them here.',
              icon: Icons.star_border_rounded,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
              children: HighlightType.values.where((t) => groups.containsKey(t)).map((t) {
                final items = groups[t]!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10, top: 8),
                      child: Text(_label(t), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: _color(t))),
                    ),
                    ...items.map((e) {
                      final s = sectionById[e.sectionId];
                      final accent = s?.color ?? _color(t);
                      final title = _entryTitle(s, e);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassCard(
                          accent: accent,
                          onTap: () async {
                            if (s == null) return;
                            await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: s, existing: e)));
                          },
                          child: Row(
                            children: <Widget>[
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: accent.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: accent.withAlpha(102)),
                                ),
                                child: Icon(Icons.push_pin_rounded, color: accent),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 4),
                                    Text(
                                      s == null ? 'Unknown section' : s.name,
                                      style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700),
                                    ),
                                    if (e.eventDateTime != null) ...<Widget>[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Event ${DateHelper.friendlyDateTime(e.eventDateTime)}',
                                        style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w700, fontSize: 12),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                  ],
                );
              }).toList(),
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.vividViolet.withAlpha(46),
        foregroundColor: AppColors.vividViolet,
        elevation: 0,
        onPressed: () {
          if (sections.isEmpty) return;
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SectionDetailScreen(section: sections.first)));
        },
        icon: const Icon(Icons.folder_open_rounded),
        label: const Text('Open Vault'),
      ),
    );
  }

  String _entryTitle(SectionModel? s, EntryModel e) {
    final primary = s?.primaryField;
    if (primary == null) return e.id;
    final v = e.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? e.id : v.toString();
  }

  String _label(HighlightType t) {
    switch (t) {
      case HighlightType.vip:
        return 'VIP';
      case HighlightType.hot:
        return 'Hot';
      case HighlightType.urgent:
        return 'Urgent';
      case HighlightType.priority:
        return 'Priority';
      case HighlightType.star:
        return 'Star';
    }
  }

  Color _color(HighlightType t) {
    switch (t) {
      case HighlightType.vip:
        return AppColors.amberVip;
      case HighlightType.hot:
        return AppColors.neonCoral;
      case HighlightType.urgent:
        return const Color(0xFFF43F5E);
      case HighlightType.priority:
        return AppColors.vividViolet;
      case HighlightType.star:
        return AppColors.electricCyan;
    }
  }
}
