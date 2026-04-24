import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/relationship_health_service.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/health_gauge.dart';
import '../entries/entry_editor_screen.dart';

enum VaultViewMode { cards, list, table, kanban }
enum VaultSort { dateAdded, lastModified, alphabetical, priority }

class SectionDetailScreen extends ConsumerStatefulWidget {
  const SectionDetailScreen({super.key, required this.section});

  final SectionModel section;

  @override
  ConsumerState<SectionDetailScreen> createState() => _SectionDetailScreenState();
}

class _SectionDetailScreenState extends ConsumerState<SectionDetailScreen> {
  VaultViewMode _view = VaultViewMode.cards;
  VaultSort _sort = VaultSort.lastModified;
  String _query = '';
  bool _highlightOnly = false;
  final Set<String> _selected = <String>{};
  bool get _bulkMode => _selected.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final entriesAsync = ref.watch(entriesControllerProvider);
    final reminders = ref.watch(remindersControllerProvider).valueOrNull ?? <ReminderModel>[];

    final all = entriesAsync.valueOrNull ?? <EntryModel>[];
    final sectionEntries = all.where((e) => e.sectionId == widget.section.id).toList();
    final filtered = _applyFilter(sectionEntries);
    final sorted = _applySort(filtered);

    final stats = _Stats(
      total: sectionEntries.length,
      highlighted: sectionEntries.where((e) => e.isHighlightActive).length,
      vip: sectionEntries.where((e) => e.isHighlightActive && e.highlightType == HighlightType.vip).length,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.section.name),
        actions: <Widget>[
          IconButton(
            tooltip: 'Analytics',
            onPressed: () => _openAnalytics(context, stats, sectionEntries),
            icon: const Icon(Icons.analytics_rounded),
          ),
          IconButton(
            tooltip: 'Add Entry',
            onPressed: () => _openEditor(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(74),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'Search ${widget.section.name}...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.trim().isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () => setState(() => _query = ''),
                                  icon: const Icon(Icons.clear_rounded),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      tooltip: 'Filter & Sort',
                      onPressed: () => _openFilterSort(context),
                      icon: Icon(Icons.tune_rounded, color: Colors.white.withAlpha(217)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SegmentedButton<VaultViewMode>(
                        segments: <ButtonSegment<VaultViewMode>>[
                          const ButtonSegment(value: VaultViewMode.cards, label: Text('Cards'), icon: Icon(Icons.view_agenda_rounded)),
                          const ButtonSegment(value: VaultViewMode.list, label: Text('List'), icon: Icon(Icons.view_list_rounded)),
                          const ButtonSegment(value: VaultViewMode.table, label: Text('Table'), icon: Icon(Icons.table_rows_rounded)),
                          if (widget.section.pipelineEnabled)
                            const ButtonSegment(value: VaultViewMode.kanban, label: Text('Kanban'), icon: Icon(Icons.view_kanban_rounded)),
                        ],
                        selected: <VaultViewMode>{_view},
                        onSelectionChanged: (s) => setState(() => _view = s.first),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      body: entriesAsync.when(
        data: (_) {
          if (sectionEntries.isEmpty) {
            return EmptyState(
              title: 'No Entries Yet',
              message: 'Create your first entry in ${widget.section.name}.',
              icon: Icons.note_add_rounded,
              actionLabel: 'Add Entry',
              onAction: () => _openEditor(context),
            );
          }

          if (sorted.isEmpty) {
            return const EmptyState(
              title: 'No Matches',
              message: 'Try changing filters or search terms.',
              icon: Icons.search_off_rounded,
            );
          }

          final child = switch (_view) {
            VaultViewMode.cards => _buildCards(sorted, reminders),
            VaultViewMode.list => _buildList(sorted, reminders),
            VaultViewMode.table => _buildTable(sorted),
            VaultViewMode.kanban => _buildKanban(sorted),
          };

          return Stack(
            children: <Widget>[
              child,
              if (_bulkMode) _BulkBar(count: _selected.length, onDelete: _bulkDelete),
            ],
          );
        },
        error: (e, _) => EmptyState(title: 'Couldn’t Load Entries', message: e.toString(), icon: Icons.error_outline_rounded),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
      floatingActionButton: _bulkMode
          ? null
          : FloatingActionButton(
              backgroundColor: scheme.primary.withAlpha(46),
              foregroundColor: scheme.primary,
              elevation: 0,
              onPressed: () => _openEditor(context),
              child: const Icon(Icons.add),
            ),
    );
  }

  List<EntryModel> _applyFilter(List<EntryModel> items) {
    var out = items;
    if (_highlightOnly) {
      out = out.where((e) => e.isHighlightActive).toList();
    }
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      out = out.where((e) => e.searchText.contains(q)).toList();
    }
    return out;
  }

  List<EntryModel> _applySort(List<EntryModel> items) {
    final list = List<EntryModel>.from(items);
    list.sort((a, b) {
      switch (_sort) {
        case VaultSort.dateAdded:
          return (b.createdAt ?? DateTime(1970)).compareTo(a.createdAt ?? DateTime(1970));
        case VaultSort.lastModified:
          return (b.updatedAt ?? b.createdAt ?? DateTime(1970)).compareTo(a.updatedAt ?? a.createdAt ?? DateTime(1970));
        case VaultSort.alphabetical:
          final t1 = _entryTitle(widget.section, a).toLowerCase();
          final t2 = _entryTitle(widget.section, b).toLowerCase();
          return t1.compareTo(t2);
        case VaultSort.priority:
          return b.priority.index.compareTo(a.priority.index);
      }
    });

    // Keep active highlights pinned on top.
    list.sort((a, b) => (b.isHighlightActive ? 1 : 0).compareTo(a.isHighlightActive ? 1 : 0));
    return list;
  }

  Widget _buildCards(List<EntryModel> entries, List<ReminderModel> reminders) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 140),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final e = entries[i];
        final rem = reminders.where((r) => r.entryId == e.id).toList();
        final score = RelationshipHealthService.compute(entry: e, remindersForEntry: rem);
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _EntryCard(
            section: widget.section,
            entry: e,
            relationshipScore: score,
            hasReminder: rem.any((r) => !r.completed),
            selected: _selected.contains(e.id),
            onTap: () => _openEditor(context, entry: e),
            onLongPress: () => _toggleSelect(e.id),
            onDelete: () => _deleteEntry(e),
          ),
        );
      },
    );
  }

  Widget _buildList(List<EntryModel> entries, List<ReminderModel> reminders) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 140),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final e = entries[i];
        final rem = reminders.where((r) => r.entryId == e.id).toList();
        final score = RelationshipHealthService.compute(entry: e, remindersForEntry: rem);
        final title = _entryTitle(widget.section, e);
        final subtitle = _preview(widget.section, e);
        final urgent = rem.any((r) => r.status == ReminderStatus.overdue);

        return GlassCard(
          accent: urgent ? AppColors.neonCoral : widget.section.color,
          onTap: () => _openEditor(context, entry: e),
          child: Row(
            children: <Widget>[
              HealthGauge(value: score),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      'Updated ${DateHelper.friendlyDate(e.updatedAt ?? e.createdAt)}',
                      style: TextStyle(color: Colors.white.withAlpha(140), fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (e.isHighlightActive) Icon(Icons.push_pin_rounded, color: e.highlightColor),
              const SizedBox(width: 8),
              if (rem.any((r) => !r.completed)) Icon(Icons.alarm_rounded, color: Colors.white.withAlpha(191)),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTable(List<EntryModel> entries) {
    final fields = widget.section.fields.take(4).toList();
    final rows = entries.map((e) {
      return DataRow(
        selected: _selected.contains(e.id),
        onSelectChanged: (_) => _toggleSelect(e.id),
        cells: <DataCell>[
          DataCell(Text(_entryTitle(widget.section, e), maxLines: 1, overflow: TextOverflow.ellipsis)),
          for (final f in fields) DataCell(Text('${e.values[f.id] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      );
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 160),
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: <DataColumn>[
          const DataColumn(label: Text('Primary')),
          for (final f in fields) DataColumn(label: Text(f.label)),
        ],
        rows: rows,
      ),
    );
  }

  Widget _buildKanban(List<EntryModel> entries) {
    final stageFieldId = _pipelineStageFieldId();
    final stages = widget.section.pipelineStages.isEmpty ? const <String>['Backlog', 'Doing', 'Done'] : widget.section.pipelineStages;

    if (stageFieldId == null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 140),
        children: const <Widget>[
          EmptyState(
            title: 'Pipeline Stage Field Missing',
            message: 'Add a field containing “Stage” (e.g., “Pipeline Stage”) to use Kanban view.',
            icon: Icons.view_kanban_rounded,
          ),
        ],
      );
    }

    final unassigned = entries.where((e) {
      final v = e.values[stageFieldId]?.toString().trim() ?? '';
      return v.isEmpty || !stages.contains(v);
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 140),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _KanbanColumn(
                title: 'Unassigned',
                accent: AppColors.neonCoral,
                height: height,
                entries: unassigned,
                onMove: (e) => _moveStage(e, stageFieldId, ''),
              ),
              const SizedBox(width: 12),
              ...stages.map((stage) {
                final items = entries.where((e) => (e.values[stageFieldId] ?? '').toString() == stage).toList();
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: _KanbanColumn(
                    title: stage,
                    accent: widget.section.color,
                    height: height,
                    entries: items,
                    onMove: (e) => _moveStage(e, stageFieldId, stage),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  String? _pipelineStageFieldId() {
    for (final f in widget.section.fields) {
      if (f.label.toLowerCase().contains('stage')) return f.id;
    }
    return null;
  }

  Future<void> _moveStage(EntryModel entry, String stageFieldId, String stage) async {
    final nextValues = Map<String, dynamic>.from(entry.values);
    nextValues[stageFieldId] = stage;
    final updated = entry.copyWith(values: nextValues);
    await ref.read(entriesControllerProvider.notifier).upsert(updated);
  }

  void _toggleSelect(String id) {
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        _selected.add(id);
      }
    });
  }

  Future<void> _bulkDelete() async {
    final ids = _selected.toList();
    setState(() => _selected.clear());
    await ref.read(entriesControllerProvider.notifier).bulkDelete(ids);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted ${ids.length} entries.')));
  }

  Future<void> _deleteEntry(EntryModel entry) async {
    await ref.read(entriesControllerProvider.notifier).delete(entry.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Entry deleted.'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => ref.read(entriesControllerProvider.notifier).upsert(entry),
        ),
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, {EntryModel? entry}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryEditorScreen(section: widget.section, existing: entry),
      ),
    );
  }

  String _entryTitle(SectionModel section, EntryModel entry) {
    final primary = section.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }

  String _preview(SectionModel section, EntryModel entry) {
    final previewFields = section.fields.where((f) => f.showInCardPreview && !f.isPrimary).take(3).toList();
    final parts = <String>[];
    for (final f in previewFields) {
      final v = entry.values[f.id];
      if (v == null) continue;
      final s = v.toString().trim();
      if (s.isEmpty) continue;
      parts.add('${f.label}: $s');
    }
    return parts.isEmpty ? 'No preview fields' : parts.join(' · ');
  }

  Future<void> _openFilterSort(BuildContext context) async {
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
              Row(
                children: <Widget>[
                  Text('Filter & Sort', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  const Spacer(),
                  IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
                ],
              ),
              SwitchListTile.adaptive(
                value: _highlightOnly,
                onChanged: (v) => setState(() => _highlightOnly = v),
                contentPadding: EdgeInsets.zero,
                title: const Text('Highlighted Only'),
              ),
              const SizedBox(height: 6),
              ListTile(
                title: const Text('Sort By', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(_sort.name),
                trailing: Icon(Icons.swap_vert_rounded, color: scheme.primary),
                onTap: () async {
                  final next = await _pickSort(context, _sort);
                  if (next == null) return;
                  setState(() => _sort = next);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<VaultSort?> _pickSort(BuildContext context, VaultSort current) async {
    return showModalBottomSheet<VaultSort>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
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
              Text('Sort', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              ...VaultSort.values.map((s) {
                return RadioListTile<VaultSort>(
                  value: s,
                  groupValue: current,
                  onChanged: (v) => Navigator.of(context).pop(v),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openAnalytics(BuildContext context, _Stats stats, List<EntryModel> entries) async {
    final scheme = Theme.of(context).colorScheme;
    final thisWeek = DateTime.now().subtract(const Duration(days: 7));
    final weekCount = entries.where((e) => (e.createdAt ?? DateTime(1970)).isAfter(thisWeek)).length;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text('Section Analytics', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  const Spacer(),
                  IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
                ],
              ),
              const SizedBox(height: 10),
              _StatRow(label: 'Total entries', value: '${stats.total}'),
              _StatRow(label: 'This week', value: '$weekCount'),
              _StatRow(label: 'Highlighted', value: '${stats.highlighted}'),
              _StatRow(label: 'VIP', value: '${stats.vip}'),
            ],
          ),
        );
      },
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: TextStyle(color: Colors.white.withOpacity(0.72), fontWeight: FontWeight.w800))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _Stats {
  const _Stats({required this.total, required this.highlighted, required this.vip});
  final int total;
  final int highlighted;
  final int vip;
}

class _BulkBar extends StatelessWidget {
  const _BulkBar({required this.count, required this.onDelete});

  final int count;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: GlassCard(
        accent: scheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            Text('$count selected', style: const TextStyle(fontWeight: FontWeight.w900)),
            const Spacer(),
            TextButton.icon(
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              label: Text('Delete', style: TextStyle(color: scheme.error, fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.section,
    required this.entry,
    required this.relationshipScore,
    required this.hasReminder,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onDelete,
  });

  final SectionModel section;
  final EntryModel entry;
  final int relationshipScore;
  final bool hasReminder;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = entry.isHighlightActive ? entry.highlightColor : section.color;
    final title = _title(section, entry);
    final previews = _previews(section, entry);
    final priority = _priorityText(entry.priority);

    return Dismissible(
      key: ValueKey<String>(entry.id),
      background: Container(
        padding: const EdgeInsets.only(left: 18),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(color: section.color.withAlpha(46), borderRadius: BorderRadius.circular(20)),
        child: Text('Edit', style: TextStyle(color: section.color, fontWeight: FontWeight.w900)),
      ),
      secondaryBackground: Container(
        padding: const EdgeInsets.only(right: 18),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(color: AppColors.neonCoral.withAlpha(46), borderRadius: BorderRadius.circular(20)),
        child: const Text('Delete', style: TextStyle(color: AppColors.neonCoral, fontWeight: FontWeight.w900)),
      ),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.endToStart) {
          onDelete();
          return true;
        }
        if (dir == DismissDirection.startToEnd) {
          onTap();
          return false;
        }
        return false;
      },
      child: GlassCard(
        accent: selected ? AppColors.amberVip : accent,
        onTap: onTap,
        child: InkWell(
          onLongPress: onLongPress,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              HealthGauge(value: relationshipScore),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                        ),
                        if (entry.isHighlightActive) Icon(Icons.push_pin_rounded, color: entry.highlightColor),
                        if (hasReminder) ...<Widget>[
                          const SizedBox(width: 6),
                          Icon(Icons.alarm_rounded, color: Colors.white.withOpacity(0.78)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        _Badge(text: priority, color: _priorityColor(entry.priority)),
                        if (entry.eventDateTime != null)
                          _Badge(
                            text: 'Event ${DateHelper.friendlyDate(entry.eventDateTime)}',
                            color: AppColors.vividViolet,
                          ),
                        if (entry.tags.isNotEmpty) _Badge(text: '${entry.tags.length} tags', color: AppColors.electricCyan),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final p in previews)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(p, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.72), fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _title(SectionModel section, EntryModel entry) {
    final primary = section.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }

  List<String> _previews(SectionModel section, EntryModel entry) {
    final fields = section.fields.where((f) => f.showInCardPreview && !f.isPrimary).take(4).toList();
    final out = <String>[];
    for (final f in fields) {
      final v = entry.values[f.id];
      if (v == null) continue;
      final s = v.toString().trim();
      if (s.isEmpty) continue;
      out.add('${f.label}: $s');
    }
    if (out.isEmpty && entry.quickNotes.trim().isNotEmpty) {
      out.add(entry.quickNotes.trim());
    }
    return out;
  }

  String _priorityText(PriorityLevel p) {
    switch (p) {
      case PriorityLevel.normal:
        return 'Normal';
      case PriorityLevel.important:
        return 'Important';
      case PriorityLevel.vip:
        return 'VIP';
    }
  }

  Color _priorityColor(PriorityLevel p) {
    switch (p) {
      case PriorityLevel.normal:
        return AppColors.electricCyan;
      case PriorityLevel.important:
        return AppColors.vividViolet;
      case PriorityLevel.vip:
        return AppColors.amberVip;
    }
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withAlpha(89)),
      ),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 12)),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.title,
    required this.accent,
    required this.height,
    required this.entries,
    required this.onMove,
  });

  final String title;
  final Color accent;
  final double height;
  final List<EntryModel> entries;
  final ValueChanged<EntryModel> onMove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DragTarget<EntryModel>(
      onAccept: onMove,
      builder: (context, candidateData, rejectedData) {
        final active = candidateData.isNotEmpty;
        return SizedBox(
          width: 280,
          height: height - 40,
          child: GlassCard(
            accent: active ? scheme.primary : accent,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: accent.withAlpha(89)),
                      ),
                      child: Text('${entries.length}', style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 12)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: entries.isEmpty
                      ? Center(
                          child: Text('Drop here', style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w800)),
                        )
                      : ListView.builder(
                          itemCount: entries.length,
                          itemBuilder: (context, i) {
                            final e = entries[i];
                            final card = Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(10),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: accent.withAlpha(46)),
                              ),
                              child: Text(
                                e.searchText.split(' ').take(6).join(' '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                            );

                            return LongPressDraggable<EntryModel>(
                              data: e,
                              feedback: Material(color: Colors.transparent, child: SizedBox(width: 260, child: card)),
                              childWhenDragging: Opacity(opacity: 0.4, child: card),
                              child: card,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
