import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';
import '../entries/entry_editor_screen.dart';
import 'section_builder_screen.dart';
import 'section_detail_screen.dart';

class SectionsManagerScreen extends ConsumerWidget {
  const SectionsManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsControllerProvider);
    final entriesAsync = ref.watch(entriesControllerProvider);
    final sections = sectionsAsync.valueOrNull ?? <SectionModel>[];
    final entries = entriesAsync.valueOrNull ?? <EntryModel>[];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('My Workspace'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Create Section',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SectionBuilderScreen())),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: sectionsAsync.when(
        data: (_) {
          if (sections.isEmpty) {
            return EmptyState(
              title: 'No Sections Yet',
              message: 'Create your first section with custom columns in The Architect.',
              icon: Icons.grid_view_rounded,
              actionLabel: 'Create Section',
              onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SectionBuilderScreen())),
            );
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
            itemCount: sections.length,
            onReorder: (oldIndex, newIndex) async {
              final list = List<SectionModel>.from(sections);
              if (newIndex > oldIndex) newIndex -= 1;
              final item = list.removeAt(oldIndex);
              list.insert(newIndex, item);
              await ref.read(sectionsControllerProvider.notifier).reorder(list);
            },
            itemBuilder: (context, index) {
              final s = sections[index];
              final sectionEntries = entries.where((e) => e.sectionId == s.id).toList();
              final preview = sectionEntries.take(2).toList();

              return Padding(
                key: ValueKey<String>(s.id),
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  accent: s.color,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SectionDetailScreen(section: s))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: s.color.withAlpha(46),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: s.color.withAlpha(102)),
                            ),
                            child: Center(
                              child: Text(
                                s.name.substring(0, 1).toUpperCase(),
                                style: TextStyle(color: s.color, fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(s.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                                const SizedBox(height: 2),
                                Text(
                                  s.description.isEmpty ? 'No description' : s.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: s.color.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: s.color.withAlpha(89)),
                            ),
                            child: Text(
                              '${sectionEntries.length}',
                              style: TextStyle(color: s.color, fontWeight: FontWeight.w900, fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ReorderableDragStartListener(
                            index: index,
                            child: Icon(Icons.drag_handle_rounded, color: Colors.white.withAlpha(166)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (preview.isNotEmpty) ...<Widget>[
                        Text('Recent', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        ...preview.map((e) {
                          final title = _entryTitle(s, e);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: <Widget>[
                                Container(width: 6, height: 6, decoration: BoxDecoration(color: s.color.withAlpha(230), shape: BoxShape.circle)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.82), fontWeight: FontWeight.w700)),
                                ),
                              ],
                            ),
                          );
                        }),
                      ] else ...<Widget>[
                        Text('No entries yet', style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700)),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: NeonButton(
                              fullWidth: false,
                              label: 'Add Entry',
                              icon: Icons.add,
                              accent: s.color,
                              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: s))),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton(
                            tooltip: 'Options',
                            onPressed: () => _sectionOptions(context, ref, s),
                            icon: Icon(Icons.more_vert_rounded, color: Colors.white.withAlpha(204)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        error: (e, _) => EmptyState(title: 'Couldn’t Load Workspace', message: e.toString(), icon: Icons.error_outline_rounded),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  String _entryTitle(SectionModel section, EntryModel entry) {
    final primary = section.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }

  Future<void> _sectionOptions(BuildContext context, WidgetRef ref, SectionModel section) async {
    final scheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(15),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: scheme.primary.withAlpha(64)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.edit_rounded),
                title: const Text('Edit Section', style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SectionBuilderScreen(existing: section)));
                },
              ),
              ListTile(
                leading: Icon(section.archived ? Icons.unarchive_rounded : Icons.archive_rounded),
                title: Text(section.archived ? 'Unarchive' : 'Archive', style: const TextStyle(fontWeight: FontWeight.w800)),
                onTap: () async {
                  Navigator.of(context).pop();
                  await ref.read(sectionsControllerProvider.notifier).archive(section.id, !section.archived);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: scheme.error),
                title: Text('Delete', style: TextStyle(fontWeight: FontWeight.w800, color: scheme.error)),
                onTap: () async {
                  Navigator.of(context).pop();
                  final ok = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Delete Section?'),
                          content: const Text('This deletes the section only. Entries remain in storage but become orphaned.'),
                          actions: <Widget>[
                            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
                            TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
                          ],
                        ),
                      ) ??
                      false;
                  if (!ok) return;
                  await ref.read(sectionsControllerProvider.notifier).delete(section.id);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

