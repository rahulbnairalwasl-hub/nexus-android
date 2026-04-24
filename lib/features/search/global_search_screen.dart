import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/extensions/string_extensions.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_model.dart';
import '../../data/models/tag_model.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/tag_chip.dart';
import '../entries/entry_editor_screen.dart';

class GlobalSearchScreen extends ConsumerStatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  ConsumerState<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends ConsumerState<GlobalSearchScreen> {
  String _query = '';
  String? _sectionId;
  final Set<String> _tagIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entries = ref.watch(entriesControllerProvider).valueOrNull ?? <EntryModel>[];
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final tags = ref.watch(tagsControllerProvider).valueOrNull ?? <TagModel>[];

    final sectionById = <String, SectionModel>{for (final s in sections) s.id: s};

    final q = _query.trim().toLowerCase();
    final filtered = entries.where((e) {
      if (_sectionId != null && e.sectionId != _sectionId) return false;
      if (_tagIds.isNotEmpty && !_tagIds.any((t) => e.tags.contains(t))) return false;
      if (q.isEmpty) return true;
      return e.searchText.fuzzyContains(q);
    }).toList();

    final grouped = <String, List<EntryModel>>{};
    for (final e in filtered) {
      grouped.putIfAbsent(e.sectionId, () => <EntryModel>[]).add(e);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('The Finder')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: scheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search',
                    hintText: 'Search across all sections...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  value: _sectionId,
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(value: null, child: Text('All sections')),
                    ...sections.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.name))),
                  ],
                  onChanged: (v) => setState(() => _sectionId = v),
                  decoration: const InputDecoration(labelText: 'Section'),
                ),
                const SizedBox(height: 10),
                if (tags.isNotEmpty) ...<Widget>[
                  Text('Tags', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: tags.map((t) {
                      final selected = _tagIds.contains(t.id);
                      return TagChip(
                        tag: t,
                        selected: selected,
                        onTap: () => setState(() {
                          if (selected) {
                            _tagIds.remove(t.id);
                          } else {
                            _tagIds.add(t.id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (q.isNotEmpty && filtered.isEmpty)
            const EmptyState(title: 'No Results', message: 'Try a different query or filter.', icon: Icons.search_off_rounded)
          else
            ...grouped.entries.map((kv) {
              final section = sectionById[kv.key];
              final items = kv.value;
              items.sort((a, b) => (b.updatedAt ?? b.createdAt ?? DateTime(1970)).compareTo(a.updatedAt ?? a.createdAt ?? DateTime(1970)));
              final accent = section?.color ?? AppColors.electricCyan;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: GlassCard(
                  accent: accent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              section?.name ?? 'Unknown section',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: accent.withAlpha(89)),
                            ),
                            child: Text('${items.length}', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...items.take(8).map((e) {
                        final title = _entryTitle(section, e);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onTap: () async {
                            if (section == null) return;
                            await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: section, existing: e)));
                          },
                          leading: Icon(e.isHighlightActive ? Icons.push_pin_rounded : Icons.notes_rounded, color: e.isHighlightActive ? e.highlightColor : Colors.white.withAlpha(179)),
                          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                          subtitle: Text(
                            e.quickNotes.trim().isEmpty ? 'Updated ${DateHelper.friendlyDateTime(e.updatedAt ?? e.createdAt)}' : e.quickNotes,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
                        );
                      }),
                      if (items.length > 8)
                        Text(
                          '+ ${items.length - 8} more',
                          style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w800),
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  String _entryTitle(SectionModel? section, EntryModel entry) {
    final primary = section?.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }
}
