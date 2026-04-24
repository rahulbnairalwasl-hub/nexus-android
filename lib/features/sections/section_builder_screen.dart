import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/section_field.dart';
import '../../data/models/section_model.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';

class SectionBuilderScreen extends ConsumerStatefulWidget {
  const SectionBuilderScreen({super.key, this.existing});

  final SectionModel? existing;

  @override
  ConsumerState<SectionBuilderScreen> createState() => _SectionBuilderScreenState();
}

class _SectionBuilderScreenState extends ConsumerState<SectionBuilderScreen> {
  late final TextEditingController _name;
  late final TextEditingController _emoji;
  late final TextEditingController _desc;

  late Color _color;
  late List<SectionField> _fields;
  bool _pipelineEnabled = false;
  final TextEditingController _stages = TextEditingController();
  bool _saveAsTemplate = false;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _name = TextEditingController(text: s?.name ?? '');
    _emoji = TextEditingController(text: s?.emoji ?? '');
    _desc = TextEditingController(text: s?.description ?? '');
    _color = s?.color ?? AppColors.electricCyan;
    _fields = List<SectionField>.from(s?.fields ?? <SectionField>[
      SectionField(label: 'Title', type: FieldType.textShort, isPrimary: true, isRequired: true, showInCardPreview: true),
      SectionField(label: 'Description', type: FieldType.textLong, showInCardPreview: true),
    ]);
    _pipelineEnabled = s?.pipelineEnabled ?? false;
    _stages.text = (s?.pipelineStages ?? const <String>[]).join(' → ');
    _saveAsTemplate = s?.savedAsTemplate ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _emoji.dispose();
    _desc.dispose();
    _stages.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Section name is required.')));
      return;
    }

    final primaryCount = _fields.where((f) => f.isPrimary).length;
    if (primaryCount != 1) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select exactly one Primary Display Field.')));
      return;
    }

    final stages = _pipelineEnabled
        ? _stages.text
            .split('→')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    final hex = '#${_color.value.toRadixString(16).substring(2).toUpperCase()}';
    final s = (widget.existing ?? SectionModel(name: name)).copyWith(
      name: name,
      emoji: _emoji.text.trim().isEmpty ? 'folder' : _emoji.text.trim(),
      description: _desc.text.trim(),
      colorHex: hex,
      fields: _fields.asMap().entries.map((e) => e.value.copyWith(order: e.key)).toList(),
      pipelineEnabled: _pipelineEnabled,
      pipelineStages: stages,
      savedAsTemplate: _saveAsTemplate,
    );

    await ref.read(sectionsControllerProvider.notifier).upsert(s);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _addField() async {
    final type = await showModalBottomSheet<FieldType>(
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
              Text('Field Type', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              ...FieldType.values.map((t) {
                return ListTile(
                  onTap: () => Navigator.of(context).pop(t),
                  title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  trailing: Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
                );
              }),
            ],
          ),
        );
      },
    );
    if (type == null) return;

    final label = await _askText('Field Label', hint: 'e.g., Phone', initial: '');
    if (label == null || label.trim().isEmpty) return;

    setState(() {
      _fields = <SectionField>[
        ..._fields,
        SectionField(
          label: label.trim(),
          type: type,
          placeholder: '',
          isRequired: false,
          showInCardPreview: type == FieldType.textShort || type == FieldType.phone || type == FieldType.email,
        ),
      ];
    });
  }

  Future<void> _suggestWithAi() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a section name first.')));
      return;
    }
    final gemini = ref.read(geminiServiceProvider);
    final suggested = await gemini.suggestColumns(sectionName: name, description: _desc.text.trim());
    if (suggested.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No AI suggestions available.')));
      return;
    }
    setState(() => _fields = suggested);
  }

  Future<String?> _askText(String title, {required String hint, required String initial}) async {
    final c = TextEditingController(text: initial);
    final result = await showDialog<String?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(controller: c, decoration: InputDecoration(hintText: hint)),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(context).pop(null), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.of(context).pop(c.text), child: const Text('OK')),
          ],
        );
      },
    );
    c.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.existing == null ? 'The Architect' : 'Edit Section'),
        actions: <Widget>[
          IconButton(onPressed: _save, icon: const Icon(Icons.check_rounded)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: _color,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Identity', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                TextField(controller: _name, decoration: const InputDecoration(labelText: 'Section Name', hintText: 'e.g., New Leads')),
                const SizedBox(height: 10),
                TextField(controller: _emoji, decoration: const InputDecoration(labelText: 'Emoji / Icon', hintText: 'e.g., 📌')),
                const SizedBox(height: 10),
                TextField(
                  controller: _desc,
                  decoration: const InputDecoration(labelText: 'Description', hintText: 'What is this section used for?'),
                  minLines: 2,
                  maxLines: 4,
                ),
                const SizedBox(height: 14),
                Text('Color Theme', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AppColors.curatedSectionColors.map((c) {
                    final selected = c.value == _color.value;
                    return InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _color = c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c.withAlpha(56),
                          shape: BoxShape.circle,
                          border: Border.all(color: (selected ? c : c.withAlpha(102)), width: selected ? 2 : 1),
                          boxShadow: <BoxShadow>[
                            BoxShadow(color: c.withOpacity(selected ? 0.35 : 0.18), blurRadius: 16, offset: const Offset(0, 10)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: scheme.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text('Columns (Fields)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                    const Spacer(),
                    NeonButton(fullWidth: false, label: 'AI Suggest', icon: Icons.auto_awesome, accent: scheme.secondary, onPressed: _suggestWithAi),
                    const SizedBox(width: 10),
                    NeonButton(fullWidth: false, label: 'Add', icon: Icons.add, accent: scheme.primary, onPressed: _addField),
                  ],
                ),
                const SizedBox(height: 10),
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _fields.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final list = List<SectionField>.from(_fields);
                      final item = list.removeAt(oldIndex);
                      list.insert(newIndex, item);
                      _fields = list;
                    });
                  },
                  itemBuilder: (context, i) {
                    final f = _fields[i];
                    return Padding(
                      key: ValueKey<String>(f.id),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        accent: f.isPrimary ? AppColors.amberVip : scheme.primary,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    f.label,
                                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(10),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: Colors.white.withAlpha(31)),
                                  ),
                                  child: Text(f.typeLabel, style: TextStyle(color: Colors.white.withOpacity(0.72), fontWeight: FontWeight.w800, fontSize: 12)),
                                ),
                                const SizedBox(width: 8),
                                ReorderableDragStartListener(
                                  index: i,
                                  child: Icon(Icons.drag_handle_rounded, color: Colors.white.withAlpha(166)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: SwitchListTile.adaptive(
                                    value: f.isRequired,
                                    onChanged: (v) => setState(() => _fields[i] = f.copyWith(isRequired: v)),
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('Required'),
                                  ),
                                ),
                                Expanded(
                                  child: SwitchListTile.adaptive(
                                    value: f.showInCardPreview,
                                    onChanged: (v) => setState(() => _fields[i] = f.copyWith(showInCardPreview: v)),
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('Preview'),
                                  ),
                                ),
                              ],
                            ),
                            SwitchListTile.adaptive(
                              value: f.isPrimary,
                              onChanged: (v) {
                                setState(() {
                                  _fields = _fields.map((x) => x.copyWith(isPrimary: x.id == f.id ? v : false)).toList();
                                });
                              },
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Primary Display Field'),
                              subtitle: Text('This becomes the title on entry cards.', style: TextStyle(color: Colors.white.withAlpha(166))),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: NeonButton(
                                    fullWidth: false,
                                    label: 'Rename',
                                    icon: Icons.edit_rounded,
                                    accent: scheme.primary,
                                    onPressed: () async {
                                      final label = await _askText('Rename Field', hint: 'Label', initial: f.label);
                                      if (label == null || label.trim().isEmpty) return;
                                      setState(() => _fields[i] = f.copyWith(label: label.trim()));
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                IconButton(
                                  tooltip: 'Remove',
                                  onPressed: () => setState(() => _fields.removeAt(i)),
                                  icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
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
                Text('Workflow', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: _pipelineEnabled,
                  onChanged: (v) => setState(() => _pipelineEnabled = v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pipeline Type (Kanban)'),
                  subtitle: Text('Enable stages like “Cold Lead → Contacted → Closed”.', style: TextStyle(color: Colors.white.withAlpha(179))),
                ),
                if (_pipelineEnabled) ...<Widget>[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _stages,
                    decoration: const InputDecoration(
                      labelText: 'Stages',
                      hintText: 'Cold Lead → Contacted → Meeting Set → Closed',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  value: _saveAsTemplate,
                  onChanged: (v) => setState(() => _saveAsTemplate = v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Save As Template'),
                  subtitle: Text('Reusable in Settings → Section Templates.', style: TextStyle(color: Colors.white.withAlpha(179))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NeonButton(label: 'Save Section', icon: Icons.check_rounded, onPressed: _save, accent: scheme.primary),
        ],
      ),
    );
  }
}

