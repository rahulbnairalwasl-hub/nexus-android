import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/gamification_service.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';
import '../entries/entry_editor_screen.dart';

class RemindersCenterScreen extends ConsumerStatefulWidget {
  const RemindersCenterScreen({super.key});

  @override
  ConsumerState<RemindersCenterScreen> createState() => _RemindersCenterScreenState();
}

class _RemindersCenterScreenState extends ConsumerState<RemindersCenterScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final remindersAsync = ref.watch(remindersControllerProvider);
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final entries = ref.watch(entriesControllerProvider).valueOrNull ?? <EntryModel>[];

    final sectionById = <String, SectionModel>{for (final s in sections) s.id: s};
    final entryById = <String, EntryModel>{for (final e in entries) e.id: e};

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('The Watchtower'),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: scheme.primary,
          tabs: const <Tab>[
            Tab(text: 'Upcoming'),
            Tab(text: 'Overdue'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: remindersAsync.when(
        data: (all) {
          final list = all;
          final upcoming = list.where((r) => r.status == ReminderStatus.upcoming).toList();
          final overdue = list.where((r) => r.status == ReminderStatus.overdue).toList();
          final done = list.where((r) => r.status == ReminderStatus.completed).toList();

          return TabBarView(
            controller: _tabs,
            children: <Widget>[
              _RemindersList(
                reminders: upcoming,
                sectionById: sectionById,
                entryById: entryById,
                onOpen: _open,
                onDone: _done,
                onDelete: _delete,
              ),
              _RemindersList(
                reminders: overdue,
                sectionById: sectionById,
                entryById: entryById,
                onOpen: _open,
                onDone: _done,
                onDelete: _delete,
                overdueGlow: true,
              ),
              _RemindersList(
                reminders: done,
                sectionById: sectionById,
                entryById: entryById,
                onOpen: _open,
                onDone: _done,
                onDelete: _delete,
              ),
            ],
          );
        },
        error: (e, _) => EmptyState(title: 'Couldn’t Load Reminders', message: e.toString(), icon: Icons.error_outline_rounded),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Future<void> _open(ReminderModel reminder, Map<String, SectionModel> sectionById, Map<String, EntryModel> entryById) async {
    final section = sectionById[reminder.sectionId];
    final entry = entryById[reminder.entryId];
    if (section == null || entry == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: section, existing: entry)));
  }

  Future<void> _done(ReminderModel reminder) async {
    await ref.read(remindersControllerProvider.notifier).markCompleted(reminder.id, true);
    final settings = ref.read(settingsControllerProvider);
    final next = GamificationService.onReminderCompleted(settings);
    await ref.read(settingsControllerProvider.notifier).update(next);
  }

  Future<void> _delete(ReminderModel reminder) async {
    await ref.read(remindersControllerProvider.notifier).delete(reminder);
  }
}

class _RemindersList extends StatefulWidget {
  const _RemindersList({
    required this.reminders,
    required this.sectionById,
    required this.entryById,
    required this.onOpen,
    required this.onDone,
    required this.onDelete,
    this.overdueGlow = false,
  });

  final List<ReminderModel> reminders;
  final Map<String, SectionModel> sectionById;
  final Map<String, EntryModel> entryById;
  final Future<void> Function(ReminderModel, Map<String, SectionModel>, Map<String, EntryModel>) onOpen;
  final Future<void> Function(ReminderModel) onDone;
  final Future<void> Function(ReminderModel) onDelete;
  final bool overdueGlow;

  @override
  State<_RemindersList> createState() => _RemindersListState();
}

class _RemindersListState extends State<_RemindersList> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    if (widget.overdueGlow) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _RemindersList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.overdueGlow != oldWidget.overdueGlow) {
      if (widget.overdueGlow) {
        _pulse.repeat(reverse: true);
      } else {
        _pulse.stop();
      }
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reminders.isEmpty) {
      return const EmptyState(title: 'Nothing Here', message: 'All clear.', icon: Icons.inbox_rounded);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
      itemCount: widget.reminders.length,
      itemBuilder: (context, i) {
        final r = widget.reminders[i];
        final section = widget.sectionById[r.sectionId];
        final entry = widget.entryById[r.entryId];
        final accent = widget.overdueGlow ? AppColors.neonCoral : (section?.color ?? Theme.of(context).colorScheme.primary);

        return AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final glow = widget.overdueGlow ? (0.16 + 0.10 * _pulse.value) : 0.14;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                accent: accent.withOpacity(1),
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: widget.overdueGlow
                        ? <BoxShadow>[BoxShadow(color: AppColors.neonCoral.withOpacity(glow), blurRadius: 26, offset: const Offset(0, 16))]
                        : null,
                  ),
                  child: Dismissible(
                    key: ValueKey<String>(r.id),
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 14),
                      child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                    secondaryBackground: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 14),
                      child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.neonCoral)),
                    ),
                    confirmDismiss: (dir) async {
                      if (dir == DismissDirection.startToEnd) {
                        await widget.onDone(r);
                        return false;
                      }
                      if (dir == DismissDirection.endToStart) {
                        await widget.onDelete(r);
                        return true;
                      }
                      return false;
                    },
                    child: InkWell(
                      onTap: () => widget.onOpen(r, widget.sectionById, widget.entryById),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(Icons.alarm_rounded, color: accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  entry == null ? 'Entry' : _entryTitle(section, entry),
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
                                ),
                              ),
                              Text(DateHelper.relativeCountdown(r.scheduledAt), style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w900)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(r.message, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withOpacity(0.78), fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                            section == null ? 'Unknown section' : section.name,
                            style: TextStyle(color: Colors.white.withAlpha(140), fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _entryTitle(SectionModel? section, EntryModel entry) {
    final primary = section?.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }
}

