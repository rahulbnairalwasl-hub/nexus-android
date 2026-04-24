import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/export_service.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';

class ExportCenterScreen extends ConsumerStatefulWidget {
  const ExportCenterScreen({super.key});

  @override
  ConsumerState<ExportCenterScreen> createState() => _ExportCenterScreenState();
}

class _ExportCenterScreenState extends ConsumerState<ExportCenterScreen> {
  String? _sectionId;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final entries = ref.watch(entriesControllerProvider).valueOrNull ?? <EntryModel>[];

    if (sections.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: EmptyState(
            title: 'Nothing to Export',
            message: 'Create a section and add entries first.',
            icon: Icons.ios_share_rounded,
          ),
        ),
      );
    }

    final section = sections.firstWhere((s) => s.id == _sectionId, orElse: () => sections.first);
    final sectionEntries = entries.where((e) => e.sectionId == section.id).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('The Broadcast')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: scheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Select Section', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: section.id,
                  items: sections.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                  onChanged: (v) => setState(() => _sectionId = v),
                  decoration: const InputDecoration(labelText: 'Section'),
                ),
                const SizedBox(height: 10),
                Text(
                  '${sectionEntries.length} entries',
                  style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.vividViolet,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Export', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                NeonButton(
                  label: _busy ? 'Working...' : 'Export CSV (Excel compatible)',
                  icon: Icons.table_view_rounded,
                  accent: scheme.primary,
                  onPressed: _busy ? null : () => _exportCsv(section, sectionEntries),
                ),
                const SizedBox(height: 10),
                NeonButton(
                  label: _busy ? 'Working...' : 'Export PDF Report',
                  icon: Icons.picture_as_pdf_rounded,
                  accent: AppColors.neonCoral,
                  onPressed: _busy ? null : () => _exportPdf(section, sectionEntries),
                ),
                const SizedBox(height: 10),
                NeonButton(
                  label: 'WhatsApp-ready Text Summary',
                  icon: Icons.message_rounded,
                  accent: AppColors.success,
                  onPressed: () => _shareText(section, sectionEntries),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.amberVip,
            child: Text(
              'Auto-export scheduling is scaffolded here for future background tasks. For now, exports are manual and shareable.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportCsv(SectionModel section, List<EntryModel> entries) async {
    setState(() => _busy = true);
    try {
      final file = await ExportService.instance.exportSectionToCsv(section: section, entries: entries);
      await ExportService.instance.shareFile(file, subject: 'NEXUS Export: ${section.name}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportPdf(SectionModel section, List<EntryModel> entries) async {
    setState(() => _busy = true);
    try {
      final file = await ExportService.instance.exportSectionToPdf(section: section, entries: entries);
      await ExportService.instance.shareFile(file, subject: 'NEXUS Report: ${section.name}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareText(SectionModel section, List<EntryModel> entries) async {
    final primary = section.primaryField;
    final lines = <String>['${section.name} — ${entries.length} entries'];
    for (final e in entries.take(10)) {
      final title = primary == null ? e.id : (e.values[primary.id] ?? e.id).toString();
      lines.add('- $title');
    }
    await ExportService.instance.shareText(lines.join('\n'), subject: 'NEXUS: ${section.name}');
  }
}
