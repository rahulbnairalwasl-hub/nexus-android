import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/providers/app_providers.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/gemini_service.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';
import '../entries/entry_editor_screen.dart';

class VoiceCommandScreen extends ConsumerStatefulWidget {
  const VoiceCommandScreen({super.key});

  @override
  ConsumerState<VoiceCommandScreen> createState() => _VoiceCommandScreenState();
}

class _VoiceCommandScreenState extends ConsumerState<VoiceCommandScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _listening = false;
  String _text = '';
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final gemini = ref.watch(geminiServiceProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Speak & Record')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: scheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Command', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Text(
                  _text.trim().isEmpty ? 'Tap the mic and speak naturally.' : _text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.35, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: NeonButton(
                        label: _listening ? 'Stop' : 'Start Mic',
                        icon: _listening ? Icons.mic_off_rounded : Icons.mic_rounded,
                        accent: scheme.primary,
                        onPressed: _toggleMic,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeonButton(
                        label: _processing ? 'Processing...' : 'Parse With AI',
                        icon: Icons.auto_awesome_rounded,
                        accent: scheme.secondary,
                        onPressed: (_processing || _text.trim().isEmpty) ? null : () => _process(gemini, sections),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: scheme.secondary,
            child: Text(
              'Example: “Add a new customer named Ahmed, phone 0501234567, met today at Dubai Mall, set follow-up next Monday.”',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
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
        setState(() => _text = res.recognizedWords);
        if (res.finalResult) {
          _speech.stop();
          if (mounted) setState(() => _listening = false);
        }
      },
    );
  }

  Future<void> _process(GeminiService gemini, List<SectionModel> sections) async {
    if (_processing) return;
    setState(() => _processing = true);
    try {
      final schema = sections.map((s) {
        final fields = s.fields.map((f) => '${f.id}:${f.label}:${f.type.name}').join(', ');
        return '${s.id}|${s.name}|$fields';
      }).join('\n');

      final prompt = '''
Parse this voice command into a draft entry.
Return STRICT JSON:
{ "sectionId": "string", "valuesByFieldLabel": { "Label": "Value" }, "eventDateTimeIso": "", "reminderAtIso": "" }
Only use a sectionId that exists in the provided schema.

SCHEMA:
$schema

VOICE:
$_text
''';

      final raw = await gemini.generatePlainText(prompt);
      final objStart = raw.indexOf('{');
      final objEnd = raw.lastIndexOf('}');
      if (objStart == -1 || objEnd == -1) throw Exception('AI returned non-JSON.');
      final obj = jsonDecode(raw.substring(objStart, objEnd + 1)) as Map<String, dynamic>;
      final sectionId = (obj['sectionId'] ?? '').toString();
      SectionModel? section;
      for (final s in sections) {
        if (s.id == sectionId) {
          section = s;
          break;
        }
      }
      section ??= sections.isNotEmpty ? sections.first : null;
      if (section == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Create a section first.')),
          );
        }
        return;
      }
      final SectionModel selectedSection = section;

      final valuesByLabel = (obj['valuesByFieldLabel'] is Map) ? Map<String, dynamic>.from(obj['valuesByFieldLabel'] as Map) : <String, dynamic>{};
      final values = <String, dynamic>{};
      for (final f in selectedSection.fields) {
        final v = valuesByLabel[f.label];
        if (v == null) continue;
        values[f.id] = v.toString();
      }

      final draft = EntryModel(
        sectionId: selectedSection.id,
        values: values,
        eventDateTime: DateTime.tryParse((obj['eventDateTimeIso'] ?? '').toString()),
      );

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EntryEditorScreen(section: selectedSection, existing: draft, treatAsNew: true),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Couldn't parse: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }
}
