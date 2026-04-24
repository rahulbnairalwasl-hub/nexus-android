import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';
import '../entries/entry_editor_screen.dart';

class ChronosScreen extends ConsumerStatefulWidget {
  const ChronosScreen({super.key});

  @override
  ConsumerState<ChronosScreen> createState() => _ChronosScreenState();
}

class _ChronosScreenState extends ConsumerState<ChronosScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  DateTime _selected = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(entriesControllerProvider).valueOrNull ?? <EntryModel>[];
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final reminders = ref.watch(remindersControllerProvider).valueOrNull ?? <ReminderModel>[];
    final sectionById = <String, SectionModel>{for (final s in sections) s.id: s};

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('The Chronos'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Map',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MapEntriesScreen(entries: entries, sectionById: sectionById))),
            icon: const Icon(Icons.map_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const <Tab>[
            Tab(text: 'Month'),
            Tab(text: 'Timeline'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: <Widget>[
          _MonthView(
            selected: _selected,
            onSelected: (d) => setState(() => _selected = d),
            entries: entries,
            sectionById: sectionById,
          ),
          _TimelineView(entries: entries, reminders: reminders, sectionById: sectionById),
        ],
      ),
    );
  }
}

class _MonthView extends StatelessWidget {
  const _MonthView({required this.selected, required this.onSelected, required this.entries, required this.sectionById});

  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final List<EntryModel> entries;
  final Map<String, SectionModel> sectionById;

  @override
  Widget build(BuildContext context) {
    final dayStart = DateTime(selected.year, selected.month, selected.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final scheduled = entries.where((e) => e.eventDateTime != null && e.eventDateTime!.isAfter(dayStart) && e.eventDateTime!.isBefore(dayEnd)).toList()
      ..sort((a, b) => a.eventDateTime!.compareTo(b.eventDateTime!));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
      children: <Widget>[
        GlassCard(
          accent: AppColors.vividViolet,
          child: CalendarDatePicker(
            initialDate: selected,
            firstDate: DateTime(DateTime.now().year - 5),
            lastDate: DateTime(DateTime.now().year + 5),
            onDateChanged: onSelected,
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          accent: AppColors.electricCyan,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Entries on ${DateHelper.friendlyDate(selected)}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              if (scheduled.isEmpty)
                Text('No events scheduled.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700))
              else
                ...scheduled.map((e) {
                  final section = sectionById[e.sectionId];
                  final accent = section?.color ?? AppColors.electricCyan;
                  final title = _title(section, e);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      accent: accent,
                      padding: const EdgeInsets.all(12),
                      onTap: () async {
                        if (section == null) return;
                        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: section, existing: e)));
                      },
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.event_rounded, color: accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                                const SizedBox(height: 4),
                                Text(DateHelper.friendlyDateTime(e.eventDateTime), style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  String _title(SectionModel? section, EntryModel entry) {
    final primary = section?.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }
}

class _TimelineView extends StatelessWidget {
  const _TimelineView({required this.entries, required this.reminders, required this.sectionById});

  final List<EntryModel> entries;
  final List<ReminderModel> reminders;
  final Map<String, SectionModel> sectionById;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final events = entries.where((e) => e.eventDateTime != null && e.eventDateTime!.isAfter(now.subtract(const Duration(days: 1)))).toList();
    events.sort((a, b) => a.eventDateTime!.compareTo(b.eventDateTime!));

    final dueReminders = reminders.where((r) => !r.completed).toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    if (events.isEmpty && dueReminders.isEmpty) {
      return const SafeArea(child: EmptyState(title: 'No Upcoming Events', message: 'Set event dates or reminders to populate your timeline.', icon: Icons.timeline_rounded));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
      children: <Widget>[
        if (dueReminders.isNotEmpty) ...<Widget>[
          Text('Reminders', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          ...dueReminders.take(12).map((r) {
            final section = sectionById[r.sectionId];
            final accent = section?.color ?? AppColors.neonCoral;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                accent: r.status == ReminderStatus.overdue ? AppColors.neonCoral : accent,
                child: Row(
                  children: <Widget>[
                    Icon(Icons.alarm_rounded, color: r.status == ReminderStatus.overdue ? AppColors.neonCoral : accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(r.message, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Text('${section?.name ?? 'Section'} · ${DateHelper.friendlyDateTime(r.scheduledAt)}', style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    Text(DateHelper.relativeCountdown(r.scheduledAt), style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
        if (events.isNotEmpty) ...<Widget>[
          Text('Events', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          ...events.take(18).map((e) {
            final section = sectionById[e.sectionId];
            final accent = section?.color ?? AppColors.vividViolet;
            final title = _title(section, e);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                accent: accent,
                child: Row(
                  children: <Widget>[
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Text('${section?.name ?? 'Section'} · ${DateHelper.friendlyDateTime(e.eventDateTime)}', style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    Text(DateHelper.relativeCountdown(e.eventDateTime!), style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  String _title(SectionModel? section, EntryModel entry) {
    final primary = section?.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }
}

class MapEntriesScreen extends StatelessWidget {
  const MapEntriesScreen({super.key, required this.entries, required this.sectionById});

  final List<EntryModel> entries;
  final Map<String, SectionModel> sectionById;

  @override
  Widget build(BuildContext context) {
    final points = entries.where((e) => e.geoTag != null).toList();
    if (points.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: EmptyState(
            title: 'No Location Entries',
            message: 'Attach a location to an entry from The Forge to see it on the map.',
            icon: Icons.map_outlined,
          ),
        ),
      );
    }

    final first = points.first.geoTag!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Map View')),
      body: GlassCard(
        accent: AppColors.electricCyan,
        padding: const EdgeInsets.all(8),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(first.latitude, first.longitude),
            initialZoom: 12,
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'nexus_intelligent_field_diary',
            ),
            MarkerLayer(
              markers: points.map((e) {
                final g = e.geoTag!;
                final section = sectionById[e.sectionId];
                final color = section?.color ?? AppColors.neonCoral;
                return Marker(
                  point: LatLng(g.latitude, g.longitude),
                  width: 46,
                  height: 46,
                  child: Icon(Icons.location_pin, color: color, size: 42),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

