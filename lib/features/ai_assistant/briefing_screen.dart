import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/providers/app_providers.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';

class BriefingScreen extends ConsumerStatefulWidget {
  const BriefingScreen({super.key});

  @override
  ConsumerState<BriefingScreen> createState() => _BriefingScreenState();
}

class _BriefingScreenState extends ConsumerState<BriefingScreen> {
  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;
  late Future<String> _briefing;

  @override
  void initState() {
    super.initState();
    _briefing = _generate();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<String> _generate() async {
    final gemini = ref.read(geminiServiceProvider);
    final sections = ref.read(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final entries = ref.read(entriesControllerProvider).valueOrNull ?? <EntryModel>[];
    final reminders = ref.read(remindersControllerProvider).valueOrNull ?? <ReminderModel>[];
    final settings = ref.read(settingsControllerProvider);

    final today = reminders.where((r) => !r.completed && r.scheduledAt.difference(DateTime.now()).inHours.abs() < 24).length;
    final overdue = reminders.where((r) => r.status == ReminderStatus.overdue).length;
    final vip = entries.where((e) => e.isHighlightActive && e.highlightType == HighlightType.vip).length;

    final prompt = '''
Create a warm, crisp morning briefing for a field diary user (5-7 short sentences).
Include: today's reminders count=$today, overdue=$overdue, VIP highlights=$vip, streak=${settings.currentStreak}, sections=${sections.length}, entries=${entries.length}.
End with 3 actionable bullets.
''';
    return gemini.generatePlainText(prompt);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Morning Briefing')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: scheme.primary,
            child: FutureBuilder<String>(
              future: _briefing,
              builder: (context, snap) {
                final text = snap.data ?? 'Generating your briefing...';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Your Nexus briefing is ready', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.35, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: NeonButton(
                            label: _speaking ? 'Stop' : 'Play',
                            icon: _speaking ? Icons.stop_rounded : Icons.play_arrow_rounded,
                            onPressed: snap.connectionState != ConnectionState.done ? null : () => _toggleSpeak(text),
                            accent: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: NeonButton(
                            label: 'Refresh',
                            icon: Icons.refresh_rounded,
                            accent: scheme.secondary,
                            onPressed: () => setState(() => _briefing = _generate()),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleSpeak(String text) async {
    if (_speaking) {
      await _tts.stop();
      setState(() => _speaking = false);
      return;
    }
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    setState(() => _speaking = true);
    await _tts.speak(text);
    if (mounted) setState(() => _speaking = false);
  }
}
