import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/ai_chat_message.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/gemini_service.dart';
import '../../shared/widgets/glass_card.dart';
import '../entries/entry_editor_screen.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<AiChatMessage> _messages = <AiChatMessage>[];

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _messages.add(
      AiChatMessage(
        role: AiRole.assistant,
        text: 'Ask me about your entries, reminders, VIPs, and follow-ups. I can also draft messages.',
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('NEXUS Mind'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Voice input',
            onPressed: _toggleMic,
            icon: Icon(_listening ? Icons.mic_off_rounded : Icons.mic_rounded),
          ),
          IconButton(
            tooltip: 'Clear',
            onPressed: () => setState(() {
              _messages
                ..clear()
                ..add(
                  AiChatMessage(
                    role: AiRole.assistant,
                    text: 'Fresh context. Ask away.',
                    createdAt: DateTime.now(),
                  ),
                );
            }),
            icon: const Icon(Icons.delete_sweep_rounded),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              itemCount: _messages.length,
              itemBuilder: (context, i) {
                final m = _messages[i];
                final isUser = m.role == AiRole.user;
                final accent = isUser ? scheme.primary : AppColors.vividViolet;
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: GlassCard(
                        accent: accent,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              m.text,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.35, fontWeight: isUser ? FontWeight.w800 : FontWeight.w700),
                            ),
                            if (m.actions.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: m.actions.map((a) {
                                  return OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: accent,
                                      side: BorderSide(color: accent.withAlpha(115)),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    ),
                                    onPressed: () => _handleAction(a),
                                    child: Text(a, style: const TextStyle(fontWeight: FontWeight.w900)),
                                  );
                                }).toList(),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              DateHelper.friendlyDateTime(m.createdAt),
                              style: TextStyle(color: Colors.white.withAlpha(140), fontWeight: FontWeight.w700, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _input,
                      decoration: const InputDecoration(
                        hintText: 'Ask NEXUS Mind...',
                        prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                      ),
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _send() async {
    final q = _input.text.trim();
    if (q.isEmpty) return;
    _input.clear();

    setState(() {
      _messages.add(AiChatMessage(role: AiRole.user, text: q, createdAt: DateTime.now()));
      _messages.add(AiChatMessage(role: AiRole.assistant, text: 'Thinking...', createdAt: DateTime.now()));
    });
    _scrollToEnd();

    final gemini = ref.read(geminiServiceProvider);
    final context = _buildContext(
      sections: ref.read(sectionsControllerProvider).valueOrNull ?? <SectionModel>[],
      entries: ref.read(entriesControllerProvider).valueOrNull ?? <EntryModel>[],
      reminders: ref.read(remindersControllerProvider).valueOrNull ?? <ReminderModel>[],
    );

    final resp = await gemini.queryWithContext(question: q, context: context);
    final actions = _actionStrings(resp.actions);

    setState(() {
      _messages.removeLast();
      _messages.add(AiChatMessage(role: AiRole.assistant, text: resp.answer.trim().isEmpty ? 'No response.' : resp.answer, createdAt: DateTime.now(), actions: actions));
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent + 240, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    });
  }

  String _buildContext({
    required List<SectionModel> sections,
    required List<EntryModel> entries,
    required List<ReminderModel> reminders,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('Sections: ${sections.length}');
    for (final s in sections.take(20)) {
      final sectionEntries = entries.where((e) => e.sectionId == s.id).toList();
      sectionEntries.sort((a, b) => (b.updatedAt ?? b.createdAt ?? DateTime(1970)).compareTo(a.updatedAt ?? a.createdAt ?? DateTime(1970)));
      buffer.writeln('- ${s.id} | ${s.name} | entries=${sectionEntries.length}');
      final primary = s.primaryField;
      for (final e in sectionEntries.take(3)) {
        final title = primary == null ? e.id : (e.values[primary.id] ?? e.id).toString();
        buffer.writeln('  * ${e.id} | $title | updated=${(e.updatedAt ?? e.createdAt)?.toIso8601String() ?? ''}');
      }
    }
    final overdue = reminders.where((r) => r.status == ReminderStatus.overdue).length;
    final upcoming = reminders.where((r) => r.status == ReminderStatus.upcoming).length;
    buffer.writeln('Reminders: total=${reminders.length} upcoming=$upcoming overdue=$overdue completed=${reminders.where((r) => r.completed).length}');
    return buffer.toString();
  }

  List<String> _actionStrings(List<AiAction> actions) {
    if (actions.isEmpty) return <String>[];
    final out = <String>[];
    for (final a in actions) {
      if (a.type == 'none') continue;
      out.add((a.title ?? a.type).trim().isEmpty ? a.type : a.title!.trim());
    }
    return out.take(3).toList();
  }

  Future<void> _handleAction(String action) async {
    // Lightweight action handling (AI can be unpredictable).
    if (action.toLowerCase().contains('open')) {
      final sections = ref.read(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
      if (sections.isNotEmpty) {
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: sections.first)));
      }
      return;
    }
    if (action.toLowerCase().contains('reminder')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tip: open an entry to set a reminder in The Forge.')));
      return;
    }
    if (action.toLowerCase().contains('vip')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tip: highlight an entry as VIP from The Forge.')));
    }
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }

    final ok = await _speech.initialize();
    if (!ok) return;
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (res) {
        setState(() => _input.text = res.recognizedWords);
        if (res.finalResult) {
          _speech.stop();
          if (mounted) setState(() => _listening = false);
        }
      },
    );
  }
}

