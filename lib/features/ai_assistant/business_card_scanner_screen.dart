import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_field.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/gemini_service.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';
import '../entries/entry_editor_screen.dart';

class BusinessCardScannerScreen extends ConsumerStatefulWidget {
  const BusinessCardScannerScreen({super.key});

  @override
  ConsumerState<BusinessCardScannerScreen> createState() => _BusinessCardScannerScreenState();
}

class _BusinessCardScannerScreenState extends ConsumerState<BusinessCardScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _file;
  BusinessCardExtract? _extract;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final gemini = ref.watch(geminiServiceProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Business Card Scanner')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: scheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Capture', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: NeonButton(
                        label: 'Camera',
                        icon: Icons.photo_camera_rounded,
                        onPressed: _busy ? null : () => _pick(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NeonButton(
                        label: 'Gallery',
                        icon: Icons.photo_library_rounded,
                        accent: scheme.secondary,
                        onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_file != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(File(_file!.path), height: 200, width: double.infinity, fit: BoxFit.cover),
                  )
                else
                  Text('No image selected.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                NeonButton(
                  label: _busy ? 'Reading...' : 'Read With Gemini Vision',
                  icon: Icons.document_scanner_rounded,
                  accent: AppColors.neonCoral,
                  onPressed: (_file == null || _busy) ? null : () => _read(gemini),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_extract != null)
            GlassCard(
              accent: AppColors.success,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Extracted', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  _kv('Name', _extract!.name),
                  _kv('Phone', _extract!.phone),
                  _kv('Email', _extract!.email),
                  _kv('Company', _extract!.company),
                  _kv('Title', _extract!.title),
                  const SizedBox(height: 12),
                  NeonButton(
                    label: 'Create Entry',
                    icon: Icons.add_circle_outline_rounded,
                    onPressed: sections.isEmpty ? null : () => _createEntry(context, sections),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _kv(String k, String? v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: <Widget>[
          SizedBox(width: 90, child: Text(k, style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w800))),
          Expanded(child: Text((v ?? '').trim().isEmpty ? '--' : v!, style: const TextStyle(fontWeight: FontWeight.w900))),
        ],
      ),
    );
  }

  Future<void> _pick(ImageSource source) async {
    final f = await _picker.pickImage(source: source, imageQuality: 85);
    if (f == null) return;
    setState(() {
      _file = f;
      _extract = null;
    });
  }

  Future<void> _read(GeminiService gemini) async {
    if (_file == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await File(_file!.path).readAsBytes();
      final extract = await gemini.extractBusinessCard(bytes);
      setState(() => _extract = extract);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couldn’t read card: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createEntry(BuildContext context, List<SectionModel> sections) async {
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
              ...sections.map((s) => ListTile(
                    leading: CircleAvatar(backgroundColor: s.color.withAlpha(51), child: Text(s.name.substring(0, 1), style: TextStyle(color: s.color, fontWeight: FontWeight.w900))),
                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                    onTap: () => Navigator.of(context).pop(s),
                  )),
            ],
          ),
        );
      },
    );
    if (!context.mounted) return;
    if (chosen == null || _extract == null) return;

    final values = <String, dynamic>{};
    for (final f in chosen.fields) {
      final label = f.label.toLowerCase();
      if (f.type == FieldType.phone && _extract!.phone != null) values[f.id] = _extract!.phone!;
      if (f.type == FieldType.email && _extract!.email != null) values[f.id] = _extract!.email!;
      if (f.type == FieldType.textShort) {
        if (label.contains('name') && _extract!.name != null) values[f.id] = _extract!.name!;
        if (label.contains('company') && _extract!.company != null) values[f.id] = _extract!.company!;
        if ((label.contains('title') || label.contains('role')) && _extract!.title != null) values[f.id] = _extract!.title!;
      }
    }

    final draft = EntryModel(sectionId: chosen.id, values: values);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryEditorScreen(section: chosen, existing: draft, treatAsNew: true),
      ),
    );
  }
}
