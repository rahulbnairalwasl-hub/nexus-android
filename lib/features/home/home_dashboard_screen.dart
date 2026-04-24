import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/mood_log_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/gemini_service.dart';
import '../../shared/widgets/expandable_fab.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';
import '../ai_assistant/voice_command_screen.dart';
import '../ai_assistant/business_card_scanner_screen.dart';
import '../entries/entry_editor_screen.dart';
import '../sections/section_detail_screen.dart';
import 'widgets/activity_heatmap.dart';

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final sectionsAsync = ref.watch(sectionsControllerProvider);
    final entriesAsync = ref.watch(entriesControllerProvider);
    final remindersAsync = ref.watch(remindersControllerProvider);

    final sections = sectionsAsync.valueOrNull ?? <SectionModel>[];
    final entries = entriesAsync.valueOrNull ?? <EntryModel>[];
    final reminders = remindersAsync.valueOrNull ?? <ReminderModel>[];
    final moodLogs = ref.watch(moodControllerProvider).valueOrNull ?? <MoodLogModel>[];

    final now = DateTime.now();
    final greeting = _greeting(now.hour);

    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrow = todayStart.add(const Duration(days: 1));
    final todayReminders = reminders.where((r) => !r.completed && r.scheduledAt.isAfter(todayStart) && r.scheduledAt.isBefore(tomorrow)).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final highlights = entries.where((e) => e.isHighlightActive).toList();
    final upcoming = reminders.where((r) => !r.completed && r.scheduledAt.isAfter(now)).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final isLoading = sectionsAsync.isLoading || entriesAsync.isLoading || remindersAsync.isLoading;

    return Stack(
      children: <Widget>[
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 120),
          children: <Widget>[
            _Header(
              greeting: greeting,
              userName: settings.userName,
              profession: settings.profession,
            ),
            const SizedBox(height: 14),
            _TodaysPulseCard(
              todayReminders: todayReminders,
              highlightsCount: highlights.length,
              streak: settings.currentStreak,
            ),
            const SizedBox(height: 14),
            GlassCard(
              accent: AppColors.vividViolet,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text('Activity Heatmap', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                      const Spacer(),
                      Text('12 weeks', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ActivityHeatmap(entries: entries),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SmartRemindersStrip(reminders: upcoming.take(10).toList()),
            const SizedBox(height: 14),
            _SectionQuickAccess(sections: sections, entries: entries),
            const SizedBox(height: 14),
            if (settings.moodModuleEnabled) ...<Widget>[
              _MoodEnergyCard(
                logs: moodLogs,
                onSave: (log) => ref.read(moodControllerProvider.notifier).upsert(log),
              ),
              const SizedBox(height: 14),
            ],
            _SmartFollowUpPredictor(entries: entries, sections: sections),
            const SizedBox(height: 14),
            _AiInsightCard(
              gemini: ref.watch(geminiServiceProvider),
              contextText: _buildInsightContext(
                userName: settings.userName,
                reminders: reminders,
                highlights: highlights,
                entries: entries,
              ),
            ),
            const SizedBox(height: 14),
            GlassCard(
              accent: AppColors.amberVip,
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.amberVip.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.amberVip.withAlpha(102)),
                    ),
                    child: const Icon(Icons.local_fire_department_rounded, color: AppColors.amberVip),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Streak', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text(
                          '${settings.currentStreak} day${settings.currentStreak == 1 ? '' : 's'} active',
                          style: TextStyle(color: Colors.white.withAlpha(191), fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  Text('Lv ${settings.level}', style: TextStyle(color: Colors.white.withAlpha(204), fontWeight: FontWeight.w900)),
                ],
              ),
            ),
            if (isLoading) ...<Widget>[
              const SizedBox(height: 14),
              GlassCard(
                accent: AppColors.electricCyan,
                child: Row(
                  children: <Widget>[
                    const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 12),
                    Text('Loading your universe...', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ],
        ),
        Positioned.fill(
          child: ExpandableFab(
            actions: <ExpandableFabAction>[
              ExpandableFabAction(
                icon: Icons.add_rounded,
                label: 'Add Entry',
                onTap: () => _addEntry(context, sections),
                color: AppColors.electricCyan,
              ),
              ExpandableFabAction(
                icon: Icons.mic_rounded,
                label: 'Voice Note',
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const VoiceCommandScreen())),
                color: AppColors.vividViolet,
              ),
              ExpandableFabAction(
                icon: Icons.document_scanner_rounded,
                label: 'Quick Scan',
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BusinessCardScannerScreen())),
                color: AppColors.neonCoral,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _greeting(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _addEntry(BuildContext context, List<SectionModel> sections) async {
    if (sections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Create a section first.')));
      return;
    }
    final chosen = await showModalBottomSheet<SectionModel>(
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
              Text('Select Section', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              ...sections.map((s) {
                return ListTile(
                  onTap: () => Navigator.of(context).pop(s),
                  leading: CircleAvatar(
                    backgroundColor: s.color.withAlpha(51),
                    child: Text(_emojiFallback(s.emoji), style: TextStyle(color: s.color, fontWeight: FontWeight.w900)),
                  ),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(s.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
                );
              }),
            ],
          ),
        );
      },
    );

    if (chosen == null) return;
    // ignore: use_build_context_synchronously
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: chosen)));
  }

  String _emojiFallback(String raw) {
    // For emoji-like ids used in templates, show a simple glyph fallback.
    switch (raw) {
      case 'target':
        return '◎';
      case 'diamond':
        return '◆';
      case 'location':
        return '⌖';
      case 'alert':
        return '!';
      case 'briefcase':
        return '▣';
      case 'check':
        return '✓';
      case 'note':
        return '✎';
      default:
        return '●';
    }
  }

  String _buildInsightContext({
    required String userName,
    required List<ReminderModel> reminders,
    required List<EntryModel> highlights,
    required List<EntryModel> entries,
  }) {
    final overdue = reminders.where((r) => r.status == ReminderStatus.overdue).length;
    final upcoming = reminders.where((r) => r.status == ReminderStatus.upcoming).length;
    final vip = highlights.where((e) => e.highlightType == HighlightType.vip).length;
    return 'User: $userName. Entries: ${entries.length}. Highlights: ${highlights.length} (VIP: $vip). Reminders: ${reminders.length} (upcoming: $upcoming, overdue: $overdue).';
  }
}

class _Header extends StatefulWidget {
  const _Header({required this.greeting, required this.userName, required this.profession});

  final String greeting;
  final String userName;
  final String profession;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(widget.greeting, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                '${widget.userName} · ${widget.profession}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withOpacity(0.72), fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                DateHelper.friendlyDateTime(_now),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withAlpha(31)),
          ),
          child: Icon(Icons.person_rounded, color: Colors.white.withAlpha(204)),
        ),
      ],
    );
  }
}

class _TodaysPulseCard extends ConsumerWidget {
  const _TodaysPulseCard({required this.todayReminders, required this.highlightsCount, required this.streak});

  final List<ReminderModel> todayReminders;
  final int highlightsCount;
  final int streak;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final gemini = ref.watch(geminiServiceProvider);
    final prompt =
        'Write a short daily briefing (2-4 lines). Reminders today: ${todayReminders.length}. Highlights: $highlightsCount. Current streak: $streak. Keep it actionable.';

    return GlassCard(
      accent: scheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Today\'s Pulse', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: scheme.primary.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: scheme.primary.withAlpha(89)),
                ),
                child: Text(
                  '${todayReminders.length} follow-ups',
                  style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FutureBuilder<String>(
            future: gemini.generatePlainText(prompt),
            builder: (context, snap) {
              final text = (snap.data ?? 'Loading your daily briefing...').trim();
              return Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.3));
            },
          ),
          const SizedBox(height: 12),
          if (todayReminders.isNotEmpty) ...<Widget>[
            Text('Next up', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            ...todayReminders.take(2).map((r) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.alarm_rounded, size: 16, color: scheme.primary.withAlpha(230)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        r.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withAlpha(217), fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(DateHelper.relativeCountdown(r.scheduledAt), style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w800)),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _SmartRemindersStrip extends StatelessWidget {
  const _SmartRemindersStrip({required this.reminders});

  final List<ReminderModel> reminders;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (reminders.isEmpty) {
      return GlassCard(
        accent: scheme.secondary,
        child: const Text('No upcoming reminders. Your runway is clear.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Smart Reminders', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: reminders.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final r = reminders[i];
              final urgent = r.status == ReminderStatus.overdue || r.scheduledAt.difference(DateTime.now()).inHours < 6;
              final accent = urgent ? AppColors.neonCoral : scheme.primary;
              return SizedBox(
                width: 260,
                child: GlassCard(
                  accent: accent,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.notifications_active_rounded, color: accent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              urgent ? 'Urgent' : 'Upcoming',
                              style: TextStyle(color: accent, fontWeight: FontWeight.w900),
                            ),
                          ),
                          Text(DateHelper.relativeCountdown(r.scheduledAt), style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        r.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SectionQuickAccess extends StatelessWidget {
  const _SectionQuickAccess({required this.sections, required this.entries});

  final List<SectionModel> sections;
  final List<EntryModel> entries;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (sections.isEmpty) {
      return GlassCard(
        accent: scheme.primary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Your Workspace', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('No sections yet. Complete onboarding or create one in Workspace.'),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('Quick Access', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            const Spacer(),
            NeonButton(
              fullWidth: false,
              label: 'Workspace',
              icon: Icons.grid_view_rounded,
              accent: scheme.primary,
              onPressed: () {},
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sections.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.25,
          ),
          itemBuilder: (context, i) {
            final s = sections[i];
            final count = entries.where((e) => e.sectionId == s.id).length;
            final lastUpdated = entries.where((e) => e.sectionId == s.id).map((e) => e.updatedAt ?? e.createdAt ?? DateTime(1970)).fold<DateTime>(
                  DateTime(1970),
                  (prev, dt) => dt.isAfter(prev) ? dt : prev,
                );
            return GlassCard(
              accent: s.color,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SectionDetailScreen(section: s))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: s.color.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: s.color.withAlpha(89)),
                        ),
                        child: Center(
                          child: Text(
                            s.name.substring(0, 1).toUpperCase(),
                            style: TextStyle(color: s.color, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: s.color.withAlpha(31),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: s.color.withAlpha(89)),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(color: s.color, fontWeight: FontWeight.w900, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(
                    lastUpdated.year == 1970 ? 'No updates yet' : 'Updated ${DateHelper.friendlyDate(lastUpdated)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _AiInsightCard extends StatefulWidget {
  const _AiInsightCard({required this.gemini, required this.contextText});

  final GeminiService gemini;
  final String contextText;

  @override
  State<_AiInsightCard> createState() => _AiInsightCardState();
}

class _MoodEnergyCard extends StatefulWidget {
  const _MoodEnergyCard({required this.logs, required this.onSave});

  final List<MoodLogModel> logs;
  final Future<void> Function(MoodLogModel) onSave;

  @override
  State<_MoodEnergyCard> createState() => _MoodEnergyCardState();
}

class _MoodEnergyCardState extends State<_MoodEnergyCard> {
  int _energy = 3;
  String _mood = 'focused';

  @override
  void initState() {
    super.initState();
    final today = DateHelper.dateKey(DateTime.now());
    final existing = widget.logs.where((e) => e.dateKey == today).toList();
    if (existing.isNotEmpty) {
      _energy = existing.first.energy.clamp(1, 5);
      _mood = existing.first.mood;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final moods = const <String>['focused', 'happy', 'tired', 'stressed', 'energized'];
    final moodEmoji = <String, String>{
      'focused': '🎯',
      'happy': '😊',
      'tired': '😴',
      'stressed': '😤',
      'energized': '⚡',
    };

    return GlassCard(
      accent: scheme.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Mood / Energy Log', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              Text(DateHelper.friendlyDate(DateTime.now()), style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          Text('Energy: $_energy/5', style: const TextStyle(fontWeight: FontWeight.w900)),
          Slider(
            value: _energy.toDouble(),
            min: 1,
            max: 5,
            divisions: 4,
            label: '$_energy',
            onChanged: (v) => setState(() => _energy = v.round()),
          ),
          const SizedBox(height: 6),
          Text('Mood', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: moods.map((m) {
              final selected = m == _mood;
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => setState(() => _mood = m),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? scheme.secondary.withAlpha(51) : Colors.white.withAlpha(10),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: scheme.secondary.withOpacity(selected ? 0.55 : 0.18)),
                  ),
                  child: Text('${moodEmoji[m] ?? ''} ${m.toUpperCase()}', style: TextStyle(color: selected ? scheme.secondary : Colors.white.withOpacity(0.78), fontWeight: FontWeight.w900, fontSize: 12)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          NeonButton(
            fullWidth: false,
            label: 'Save Log',
            icon: Icons.check_rounded,
            accent: scheme.secondary,
            onPressed: () async {
              final log = MoodLogModel(dateKey: DateHelper.dateKey(DateTime.now()), energy: _energy, mood: _mood);
              await widget.onSave(log);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mood/energy saved.')));
            },
          ),
        ],
      ),
    );
  }
}

class _SmartFollowUpPredictor extends StatelessWidget {
  const _SmartFollowUpPredictor({required this.entries, required this.sections});

  final List<EntryModel> entries;
  final List<SectionModel> sections;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sectionById = <String, SectionModel>{for (final s in sections) s.id: s};
    final now = DateTime.now();

    final candidates = entries.where((e) {
      final last = e.lastContactDate ?? e.updatedAt ?? e.createdAt;
      if (last == null) return false;
      final days = now.difference(last).inDays;
      if (days < 7) return false;
      final important = e.priority != PriorityLevel.normal || e.isHighlightActive;
      return important;
    }).toList()
      ..sort((a, b) {
        final da = now.difference(a.lastContactDate ?? a.updatedAt ?? a.createdAt ?? now).inDays;
        final db = now.difference(b.lastContactDate ?? b.updatedAt ?? b.createdAt ?? now).inDays;
        return db.compareTo(da);
      });

    if (candidates.isEmpty) {
      return GlassCard(
        accent: scheme.primary,
        child: Text(
          'Smart Follow-up Predictor: no high-priority contacts are overdue right now.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    return GlassCard(
      accent: AppColors.neonCoral,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Smart Follow-up Predictor', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              Icon(Icons.bolt_rounded, color: AppColors.neonCoral.withAlpha(230)),
            ],
          ),
          const SizedBox(height: 10),
          ...candidates.take(3).map((e) {
            final section = sectionById[e.sectionId];
            final accent = section?.color ?? scheme.primary;
            final title = _entryTitle(section, e);
            final days = now.difference(e.lastContactDate ?? e.updatedAt ?? e.createdAt ?? now).inDays;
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
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Text('No contact for $days days', style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700)),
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
    );
  }

  String _entryTitle(SectionModel? section, EntryModel entry) {
    final primary = section?.primaryField;
    if (primary == null) return entry.id;
    final v = entry.values[primary.id];
    return (v == null || v.toString().trim().isEmpty) ? entry.id : v.toString();
  }
}

class _AiInsightCardState extends State<_AiInsightCard> {
  late final Future<String> _future;

  @override
  void initState() {
    super.initState();
    final prompt =
        'Generate one daily rotating insight (1-2 sentences) for a field diary user. Be specific and helpful. Context: ${widget.contextText}';
    _future = widget.gemini.generatePlainText(prompt);
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('AI Insight', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              Icon(Icons.psychology_rounded, color: AppColors.success.withAlpha(230)),
            ],
          ),
          const SizedBox(height: 10),
          FutureBuilder<String>(
            future: _future,
            builder: (context, snap) {
              final text = (snap.data ?? 'Generating insight...').trim();
              return Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.3));
            },
          ),
        ],
      ),
    );
  }
}
