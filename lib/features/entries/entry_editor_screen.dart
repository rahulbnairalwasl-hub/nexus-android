import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/validators.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_field.dart';
import '../../data/models/section_model.dart';
import '../../data/models/tag_model.dart';
import '../../shared/services/gamification_service.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/tag_chip.dart';

class EntryEditorScreen extends ConsumerStatefulWidget {
  const EntryEditorScreen({super.key, required this.section, this.existing, this.treatAsNew = false});

  final SectionModel section;
  final EntryModel? existing;
  final bool treatAsNew;

  @override
  ConsumerState<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends ConsumerState<EntryEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _record = AudioRecorder();

  late Map<String, dynamic> _values;
  late PriorityLevel _priority;

  bool _highlighted = false;
  HighlightType _highlightType = HighlightType.star;
  final TextEditingController _highlightNote = TextEditingController();
  DateTime? _highlightExpiry;

  DateTime? _eventDateTime;
  DateTime? _lastContactDate;

  bool _reminderEnabled = false;
  DateTime? _reminderAt;
  ReminderType _reminderType = ReminderType.single;
  final TextEditingController _reminderMessage = TextEditingController();

  final Set<String> _selectedTagIds = <String>{};
  final List<EntryAttachment> _attachments = <EntryAttachment>[];
  final TextEditingController _quickNotes = TextEditingController();
  bool _previewNotes = false;

  GeoTag? _geoTag;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _values = Map<String, dynamic>.from(existing?.values ?? <String, dynamic>{});
    for (final f in widget.section.fields) {
      _values.putIfAbsent(f.id, () => f.defaultValue());
    }

    _priority = existing?.priority ?? PriorityLevel.normal;
    _highlighted = existing?.highlighted ?? false;
    _highlightType = existing?.highlightType ?? HighlightType.star;
    _highlightNote.text = existing?.highlightNote ?? '';
    _highlightExpiry = existing?.highlightExpiry;
    _eventDateTime = existing?.eventDateTime;
    _lastContactDate = existing?.lastContactDate;
    _reminderEnabled = !widget.treatAsNew && (existing?.reminderId != null);
    _selectedTagIds.addAll(existing?.tags ?? const <String>[]);
    _attachments.addAll(existing?.attachments ?? const <EntryAttachment>[]);
    _quickNotes.text = existing?.quickNotes ?? '';
    _geoTag = existing?.geoTag;

    if (_reminderEnabled) {
      final reminders = ref.read(remindersControllerProvider).valueOrNull ?? <ReminderModel>[];
      final r = _findReminder(reminders, existing?.reminderId);
      if (r != null) {
        _reminderAt = r.scheduledAt;
        _reminderType = r.type;
        _reminderMessage.text = r.message;
      }
    }
  }

  @override
  void dispose() {
    _highlightNote.dispose();
    _reminderMessage.dispose();
    _quickNotes.dispose();
    _record.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tags = ref.watch(tagsControllerProvider).valueOrNull ?? <TagModel>[];
    final title = widget.existing == null || widget.treatAsNew ? 'The Forge' : 'Edit Entry';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(title),
        actions: <Widget>[
          IconButton(
            tooltip: 'Duplicate',
            onPressed: widget.existing == null ? null : () => _duplicate(context),
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            tooltip: 'Save',
            onPressed: _saving ? null : () => _saveAndPop(context),
            icon: const Icon(Icons.check_rounded),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : () => _saveAndPop(context),
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: scheme.primary.withOpacity(0.16),
                    foregroundColor: scheme.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: scheme.primary.withAlpha(115))),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _saveAndAddAnother,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Save & New'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.secondary,
                    side: BorderSide(color: scheme.secondary.withAlpha(115)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 140),
          children: <Widget>[
            GlassCard(
              accent: widget.section.color,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Fields', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  ...(widget.section.fields.toList()..sort((a, b) => a.order.compareTo(b.order))).map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _FieldInput(
                        field: f,
                        value: _values[f.id],
                        tags: tags,
                        onChanged: (v) => setState(() => _values[f.id] = v),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _PriorityCard(
              priority: _priority,
              onChanged: (p) => setState(() => _priority = p),
            ),
            const SizedBox(height: 14),
            _HighlightCard(
              enabled: _highlighted,
              type: _highlightType,
              note: _highlightNote,
              expiry: _highlightExpiry,
              onEnabled: (v) => setState(() => _highlighted = v),
              onType: (t) => setState(() => _highlightType = t),
              onExpiry: (dt) => setState(() => _highlightExpiry = dt),
            ),
            const SizedBox(height: 14),
            _DatesCard(
              createdAt: widget.existing?.createdAt,
              eventDateTime: _eventDateTime,
              lastContactDate: _lastContactDate,
              onEvent: (dt) => setState(() => _eventDateTime = dt),
              onLastContact: (dt) => setState(() => _lastContactDate = dt),
            ),
            const SizedBox(height: 14),
            _ReminderCard(
              enabled: _reminderEnabled,
              type: _reminderType,
              scheduledAt: _reminderAt,
              message: _reminderMessage,
              onEnabled: (v) => setState(() => _reminderEnabled = v),
              onType: (t) => setState(() => _reminderType = t),
              onAt: (dt) => setState(() => _reminderAt = dt),
            ),
            const SizedBox(height: 14),
            _TagsCard(
              tags: tags,
              selectedTagIds: _selectedTagIds,
              onAddTag: () => _addTag(context),
              onToggle: (id) => setState(() {
                if (_selectedTagIds.contains(id)) {
                  _selectedTagIds.remove(id);
                } else {
                  _selectedTagIds.add(id);
                }
              }),
            ),
            const SizedBox(height: 14),
            _AttachmentsCard(
              attachments: _attachments,
              onAddImage: () => _addImage(),
              onAddVoice: () => _addVoice(),
              onRemove: (id) => setState(() => _attachments.removeWhere((a) => a.id == id)),
            ),
            const SizedBox(height: 14),
            _LocationCard(
              geoTag: _geoTag,
              onPick: _pickLocation,
              onClear: () => setState(() => _geoTag = null),
            ),
            const SizedBox(height: 14),
            _NotesCard(
              controller: _quickNotes,
              preview: _previewNotes,
              onTogglePreview: () => setState(() => _previewNotes = !_previewNotes),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveAndPop(BuildContext context) async {
    final ok = await _saveInternal();
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _saveAndAddAnother() async {
    final ok = await _saveInternal();
    if (!ok || !mounted) return;
    setState(() {
      _values = <String, dynamic>{for (final f in widget.section.fields) f.id: f.defaultValue()};
      _priority = PriorityLevel.normal;
      _highlighted = false;
      _highlightType = HighlightType.star;
      _highlightNote.clear();
      _highlightExpiry = null;
      _eventDateTime = null;
      _lastContactDate = null;
      _reminderEnabled = false;
      _reminderAt = null;
      _reminderType = ReminderType.single;
      _reminderMessage.clear();
      _selectedTagIds.clear();
      _attachments.clear();
      _quickNotes.clear();
      _geoTag = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved. Ready for the next one.')));
  }

  Future<bool> _saveInternal() async {
    if (_saving) return false;
    final valid = _formKey.currentState?.validate() ?? true;
    if (!valid) return false;

    setState(() => _saving = true);
    try {
      final entriesRepo = ref.read(entriesRepositoryProvider);
      if (widget.existing == null || widget.treatAsNew) {
        final dupKeys = widget.section.fields.where((f) => f.type == FieldType.phone || f.type == FieldType.email).map((f) => f.id).toList();
        final dups = entriesRepo.possibleDuplicates(sectionId: widget.section.id, values: _values, keys: dupKeys);
        if (dups.isNotEmpty) {
          final proceed = await _confirmDuplicate(dups.first);
          if (!proceed) {
            setState(() => _saving = false);
            return false;
          }
        }
      }

      final now = DateTime.now();
      final base = widget.treatAsNew ? null : widget.existing;
      final entry = EntryModel(
        id: base?.id,
        sectionId: widget.section.id,
        values: _values,
        createdAt: base?.createdAt ?? now,
        updatedAt: now,
        eventDateTime: _eventDateTime,
        lastContactDate: _lastContactDate ?? now,
        priority: _priority,
        highlighted: _highlighted,
        highlightType: _highlighted ? _highlightType : null,
        highlightNote: _highlighted ? _highlightNote.text.trim() : null,
        highlightExpiry: _highlighted ? _highlightExpiry : null,
        tags: _selectedTagIds.toList(),
        reminderId: base?.reminderId,
        attachments: List<EntryAttachment>.from(_attachments),
        quickNotes: _quickNotes.text,
        geoTag: _geoTag,
      );

      // Reminder handling.
      final reminders = ref.read(remindersControllerProvider).valueOrNull ?? <ReminderModel>[];
      ReminderModel? existingReminder;
      if (entry.reminderId != null) {
        existingReminder = _findReminder(reminders, entry.reminderId);
      }

      var entryToSave = entry;
      if (_reminderEnabled) {
        final when = _computeReminderTime(entry);
        if (when == null) {
          setState(() => _saving = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick a reminder time.')));
          return false;
        }

        final message = _reminderMessage.text.trim().isEmpty ? _autoReminderMessage(entry) : _reminderMessage.text.trim();
        final reminder = (existingReminder ??
                ReminderModel(
                  entryId: entry.id,
                  sectionId: widget.section.id,
                  scheduledAt: when,
                  message: message,
                  type: _reminderType,
                ))
            .copyWith(
          scheduledAt: when,
          message: message,
          type: _reminderType,
          entryId: entry.id,
          sectionId: widget.section.id,
        );

        await ref.read(remindersControllerProvider.notifier).upsert(
              reminder,
              notificationsEnabled: ref.read(settingsControllerProvider).notificationsEnabled,
            );
        entryToSave = entry.copyWith(reminderId: reminder.id);
      } else {
        if (existingReminder != null) {
          await ref.read(remindersControllerProvider.notifier).delete(existingReminder);
          entryToSave = entry.copyWith(clearReminderId: true);
        }
      }

      await ref.read(entriesControllerProvider.notifier).upsert(entryToSave);

      // Gamification/streak.
      if (widget.existing == null || widget.treatAsNew) {
        final settings = ref.read(settingsControllerProvider);
        final next = GamificationService.onEntryAdded(settings, when: now);
        await ref.read(settingsControllerProvider.notifier).update(next);
      }

      return true;
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couldn’t save: $e')));
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  DateTime? _computeReminderTime(EntryModel entry) {
    if (_reminderType == ReminderType.single) return _reminderAt;
    if (_reminderType == ReminderType.recurring) return _reminderAt;
    if (_reminderType == ReminderType.countdown) {
      if (entry.eventDateTime == null) return null;
      final base = entry.eventDateTime!;
      final offsetDays = 2;
      return base.subtract(Duration(days: offsetDays));
    }
    return _reminderAt;
  }

  String _autoReminderMessage(EntryModel entry) {
    final primary = widget.section.primaryField;
    final title = primary == null ? widget.section.name : (entry.values[primary.id] ?? widget.section.name).toString();
    return 'Follow up: $title';
  }

  Future<bool> _confirmDuplicate(EntryModel existing) async {
    final title = (existing.values[widget.section.primaryField?.id] ?? existing.id).toString();
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Possible Duplicate'),
        content: Text('This looks similar to: $title'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Create Anyway')),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _duplicate(BuildContext context) async {
    if (widget.existing == null) return;
    final copy = EntryModel(
      sectionId: widget.section.id,
      values: Map<String, dynamic>.from(_values),
      priority: _priority,
      highlighted: _highlighted,
      highlightType: _highlightType,
      highlightNote: _highlightNote.text.trim().isEmpty ? null : _highlightNote.text.trim(),
      highlightExpiry: _highlightExpiry,
      eventDateTime: _eventDateTime,
      lastContactDate: _lastContactDate,
      tags: _selectedTagIds.toList(),
      attachments: List<EntryAttachment>.from(_attachments),
      quickNotes: _quickNotes.text,
      geoTag: _geoTag,
    );
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => EntryEditorScreen(section: widget.section, existing: copy, treatAsNew: true)),
    );
  }

  Future<void> _addImage() async {
    final source = await showModalBottomSheet<ImageSource>(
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
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: const Text('Camera', style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Gallery', style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );
    if (source == null) return;
    final file = await _picker.pickImage(source: source, imageQuality: 78);
    if (file == null) return;
    setState(() => _attachments.add(EntryAttachment(type: 'image', path: file.path)));
  }

  Future<void> _addVoice() async {
    try {
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/nexus_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      if (await _record.hasPermission()) {
        await _record.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Recording...'),
            content: const Text('Tap Stop to save the voice note.'),
            actions: <Widget>[
              TextButton(
                onPressed: () async {
                  await _record.stop();
                  if (mounted) Navigator.of(context).pop();
                },
                child: const Text('Stop'),
              ),
            ],
          ),
        );
        if (File(path).existsSync()) {
          setState(() => _attachments.add(EntryAttachment(type: 'voice', path: path)));
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Microphone permission denied.')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couldn’t record: $e')));
    }
  }

  Future<void> _pickLocation() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() => _geoTag = GeoTag(latitude: pos.latitude, longitude: pos.longitude));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Couldn’t get location: $e')));
    }
  }

  Future<void> _addTag(BuildContext context) async {
    final labelCtrl = TextEditingController();
    Color color = AppColors.electricCyan;
    final created = await showDialog<TagModel?>(
      context: context,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return AlertDialog(
          title: const Text('New Tag'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label')),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: AppColors.curatedSectionColors.map((c) {
                  return InkWell(
                    onTap: () => color = c,
                    child: Container(width: 28, height: 28, decoration: BoxDecoration(color: c.withAlpha(56), shape: BoxShape.circle, border: Border.all(color: c.withAlpha(115)))),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(onPressed: () => Navigator.of(context).pop(null), child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final label = labelCtrl.text.trim();
                if (label.isEmpty) return;
                final hex = '#${color.value.toRadixString(16).substring(2).toUpperCase()}';
                Navigator.of(context).pop(TagModel(label: label, colorHex: hex));
              },
              child: Text('Create', style: TextStyle(color: scheme.primary)),
            ),
          ],
        );
      },
    );
    labelCtrl.dispose();
    if (created == null) return;
    await ref.read(tagsControllerProvider.notifier).upsert(created);
    setState(() => _selectedTagIds.add(created.id));
  }

  ReminderModel? _findReminder(List<ReminderModel> reminders, String? id) {
    if (id == null) return null;
    for (final r in reminders) {
      if (r.id == id) return r;
    }
    return null;
  }
}

class _FieldInput extends StatelessWidget {
  const _FieldInput({required this.field, required this.value, required this.tags, required this.onChanged});

  final SectionField field;
  final dynamic value;
  final List<TagModel> tags;
  final ValueChanged<dynamic> onChanged;

  @override
  Widget build(BuildContext context) {
    final requiredValidator = field.isRequired ? (String? v) => Validators.required(v, label: field.label) : null;

    switch (field.type) {
      case FieldType.textShort:
        return TextFormField(
          initialValue: (value ?? '').toString(),
          decoration: InputDecoration(labelText: field.label, hintText: field.placeholder),
          validator: requiredValidator,
          onChanged: (v) => onChanged(v),
        );
      case FieldType.textLong:
        return TextFormField(
          initialValue: (value ?? '').toString(),
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(labelText: field.label, hintText: field.placeholder),
          validator: requiredValidator,
          onChanged: (v) => onChanged(v),
        );
      case FieldType.number:
        return TextFormField(
          initialValue: (value ?? '').toString(),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: field.label, hintText: field.placeholder),
          validator: (v) => requiredValidator?.call(v) ?? Validators.number(v),
          onChanged: (v) => onChanged(v),
        );
      case FieldType.currency:
        return TextFormField(
          initialValue: (value ?? '').toString(),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: field.label, prefixText: 'AED '),
          validator: (v) => requiredValidator?.call(v) ?? Validators.number(v),
          onChanged: (v) => onChanged(v),
        );
      case FieldType.phone:
        return TextFormField(
          initialValue: (value ?? '').toString(),
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: field.label,
            suffixIcon: IconButton(
              tooltip: 'Call',
              icon: const Icon(Icons.call_rounded),
              onPressed: () async {
                final phone = (value ?? '').toString().trim();
                if (phone.isEmpty) return;
                final uri = Uri.parse('tel:$phone');
                await launchUrl(uri);
              },
            ),
          ),
          validator: (v) => requiredValidator?.call(v) ?? Validators.phone(v),
          onChanged: (v) => onChanged(v),
        );
      case FieldType.email:
        return TextFormField(
          initialValue: (value ?? '').toString(),
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: field.label,
            suffixIcon: IconButton(
              tooltip: 'Email',
              icon: const Icon(Icons.email_rounded),
              onPressed: () async {
                final email = (value ?? '').toString().trim();
                if (email.isEmpty) return;
                final uri = Uri.parse('mailto:$email');
                await launchUrl(uri);
              },
            ),
          ),
          validator: (v) => requiredValidator?.call(v) ?? Validators.email(v),
          onChanged: (v) => onChanged(v),
        );
      case FieldType.url:
        return TextFormField(
          initialValue: (value ?? '').toString(),
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: field.label,
            suffixIcon: IconButton(
              tooltip: 'Open',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () async {
                final u = (value ?? '').toString().trim();
                if (u.isEmpty) return;
                final uri = Uri.tryParse(u.startsWith('http') ? u : 'https://$u');
                if (uri == null) return;
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
            ),
          ),
          validator: requiredValidator,
          onChanged: (v) => onChanged(v),
        );
      case FieldType.checkbox:
        return SwitchListTile.adaptive(
          value: (value ?? false) == true,
          onChanged: (v) => onChanged(v),
          contentPadding: EdgeInsets.zero,
          title: Text(field.label, style: const TextStyle(fontWeight: FontWeight.w800)),
        );
      case FieldType.rating:
        final rating = (value is num) ? value.toInt() : int.tryParse((value ?? '0').toString()) ?? 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(field.label, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Row(
              children: List<Widget>.generate(5, (i) {
                final filled = i < rating;
                return IconButton(
                  onPressed: () => onChanged(i + 1),
                  icon: Icon(filled ? Icons.star_rounded : Icons.star_border_rounded),
                );
              }),
            ),
          ],
        );
      case FieldType.progress:
        final progress = (value is num) ? value.toDouble() : double.tryParse((value ?? '0').toString()) ?? 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('${field.label} (${progress.round()}%)', style: const TextStyle(fontWeight: FontWeight.w900)),
            Slider(
              value: progress.clamp(0, 100),
              min: 0,
              max: 100,
              divisions: 20,
              onChanged: (v) => onChanged(v.round()),
            ),
          ],
        );
      case FieldType.date:
      case FieldType.dateTime:
        final dt = DateTime.tryParse((value ?? '').toString());
        return _DatePickerTile(
          label: field.label,
          value: dt,
          includeTime: field.type == FieldType.dateTime,
          onChanged: (v) => onChanged(v?.toIso8601String() ?? ''),
        );
      case FieldType.tags:
        final selected = (value is List) ? value.map((e) => e.toString()).toSet() : <String>{};
        return _TagsField(
          label: field.label,
          tags: tags,
          selected: selected,
          onChanged: (ids) => onChanged(ids.toList()),
        );
      case FieldType.image:
      case FieldType.voice:
      case FieldType.location:
      case FieldType.color:
        return Text(
          '${field.typeLabel} is managed in the Attachments/Location panels.',
          style: TextStyle(color: Colors.white.withAlpha(179)),
        );
    }
  }
}

class _TagsField extends StatefulWidget {
  const _TagsField({required this.label, required this.tags, required this.selected, required this.onChanged});

  final String label;
  final List<TagModel> tags;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  State<_TagsField> createState() => _TagsFieldState();
}

class _TagsFieldState extends State<_TagsField> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.selected);
  }

  @override
  void didUpdateWidget(covariant _TagsField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      _selected = Set<String>.from(widget.selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.label, style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.tags.map((t) {
            final selected = _selected.contains(t.id);
            return TagChip(
              tag: t,
              selected: selected,
              onTap: () {
                setState(() {
                  if (selected) {
                    _selected.remove(t.id);
                  } else {
                    _selected.add(t.id);
                  }
                });
                widget.onChanged(_selected);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  const _DatePickerTile({required this.label, required this.value, required this.includeTime, required this.onChanged});

  final String label;
  final DateTime? value;
  final bool includeTime;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(value == null ? 'Not set' : (includeTime ? DateHelper.friendlyDateTime(value) : DateHelper.friendlyDate(value))),
      trailing: const Icon(Icons.calendar_today_rounded),
      onTap: () async {
        final now = DateTime.now();
        final date = await showDatePicker(
          context: context,
          initialDate: value ?? now,
          firstDate: DateTime(now.year - 5),
          lastDate: DateTime(now.year + 5),
        );
        if (date == null) return;
        if (!includeTime) {
          onChanged(DateTime(date.year, date.month, date.day));
          return;
        }
        final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(value ?? now));
        if (time == null) return;
        onChanged(DateTime(date.year, date.month, date.day, time.hour, time.minute));
      },
    );
  }
}

class _PriorityCard extends StatelessWidget {
  const _PriorityCard({required this.priority, required this.onChanged});

  final PriorityLevel priority;
  final ValueChanged<PriorityLevel> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.vividViolet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Priority', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          SegmentedButton<PriorityLevel>(
            segments: const <ButtonSegment<PriorityLevel>>[
              ButtonSegment(value: PriorityLevel.normal, label: Text('Normal')),
              ButtonSegment(value: PriorityLevel.important, label: Text('Important')),
              ButtonSegment(value: PriorityLevel.vip, label: Text('VIP')),
            ],
            selected: <PriorityLevel>{priority},
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        ],
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.enabled,
    required this.type,
    required this.note,
    required this.expiry,
    required this.onEnabled,
    required this.onType,
    required this.onExpiry,
  });

  final bool enabled;
  final HighlightType type;
  final TextEditingController note;
  final DateTime? expiry;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<HighlightType> onType;
  final ValueChanged<DateTime?> onExpiry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      accent: AppColors.amberVip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Highlight', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              Switch.adaptive(value: enabled, onChanged: onEnabled),
            ],
          ),
          if (enabled) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: HighlightType.values.map((t) {
                final selected = t == type;
                final c = _colorForType(t);
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onType(t),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? c.withAlpha(56) : Colors.white.withAlpha(10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: c.withOpacity(selected ? 0.55 : 0.2)),
                    ),
                    child: Text(_labelForType(t), style: TextStyle(color: selected ? c : Colors.white.withAlpha(191), fontWeight: FontWeight.w900)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Highlight Note', hintText: 'Why is this entry highlighted?'),
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Highlight Expiry', style: TextStyle(fontWeight: FontWeight.w900)),
              subtitle: Text(expiry == null ? 'Never' : DateHelper.friendlyDate(expiry)),
              trailing: Icon(Icons.timer_rounded, color: scheme.primary),
              onTap: () async {
                final now = DateTime.now();
                final date = await showDatePicker(
                  context: context,
                  initialDate: expiry ?? now.add(const Duration(days: 7)),
                  firstDate: now.subtract(const Duration(days: 1)),
                  lastDate: now.add(const Duration(days: 365)),
                );
                if (date == null) return;
                onExpiry(DateTime(date.year, date.month, date.day, 23, 59));
              },
              onLongPress: () => onExpiry(null),
            ),
            const SizedBox(height: 6),
            Text('Long-press expiry to clear.', style: TextStyle(color: Colors.white.withAlpha(153), fontWeight: FontWeight.w700, fontSize: 12)),
          ] else ...<Widget>[
            const SizedBox(height: 6),
            Text('Off. Highlights pin entries and add a neon glow.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }

  String _labelForType(HighlightType t) {
    switch (t) {
      case HighlightType.star:
        return 'Star';
      case HighlightType.hot:
        return 'Hot';
      case HighlightType.vip:
        return 'VIP';
      case HighlightType.urgent:
        return 'Urgent';
      case HighlightType.priority:
        return 'Priority';
    }
  }

  Color _colorForType(HighlightType t) {
    switch (t) {
      case HighlightType.hot:
        return AppColors.neonCoral;
      case HighlightType.vip:
        return AppColors.amberVip;
      case HighlightType.urgent:
        return const Color(0xFFF43F5E);
      case HighlightType.priority:
        return AppColors.vividViolet;
      case HighlightType.star:
        return AppColors.electricCyan;
    }
  }
}

class _DatesCard extends StatelessWidget {
  const _DatesCard({
    required this.createdAt,
    required this.eventDateTime,
    required this.lastContactDate,
    required this.onEvent,
    required this.onLastContact,
  });

  final DateTime? createdAt;
  final DateTime? eventDateTime;
  final DateTime? lastContactDate;
  final ValueChanged<DateTime?> onEvent;
  final ValueChanged<DateTime?> onLastContact;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.electricCyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Dates', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Created', style: TextStyle(fontWeight: FontWeight.w900)),
            subtitle: Text(createdAt == null ? 'New entry' : DateHelper.friendlyDateTime(createdAt)),
            trailing: const Icon(Icons.lock_clock_rounded),
          ),
          _DatePickerTile(label: 'Event Date & Time', value: eventDateTime, includeTime: true, onChanged: onEvent),
          _DatePickerTile(label: 'Last Contact Date', value: lastContactDate, includeTime: true, onChanged: onLastContact),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.enabled,
    required this.type,
    required this.scheduledAt,
    required this.message,
    required this.onEnabled,
    required this.onType,
    required this.onAt,
  });

  final bool enabled;
  final ReminderType type;
  final DateTime? scheduledAt;
  final TextEditingController message;
  final ValueChanged<bool> onEnabled;
  final ValueChanged<ReminderType> onType;
  final ValueChanged<DateTime?> onAt;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.neonCoral,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Reminder', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              Switch.adaptive(value: enabled, onChanged: onEnabled),
            ],
          ),
          if (enabled) ...<Widget>[
            const SizedBox(height: 10),
            SegmentedButton<ReminderType>(
              segments: const <ButtonSegment<ReminderType>>[
                ButtonSegment(value: ReminderType.single, label: Text('Single')),
                ButtonSegment(value: ReminderType.recurring, label: Text('Recurring')),
                ButtonSegment(value: ReminderType.countdown, label: Text('Countdown')),
              ],
              selected: <ReminderType>{type},
              onSelectionChanged: (s) => onType(s.first),
            ),
            const SizedBox(height: 10),
            _DatePickerTile(label: 'Reminder At', value: scheduledAt, includeTime: true, onChanged: onAt),
            const SizedBox(height: 6),
            TextField(
              controller: message,
              decoration: const InputDecoration(labelText: 'Message (optional)', hintText: 'Auto-generated if empty'),
              minLines: 1,
              maxLines: 2,
            ),
            const SizedBox(height: 6),
            Text('Action buttons: Done, Snooze, Open (Android).', style: TextStyle(color: Colors.white.withAlpha(166), fontWeight: FontWeight.w700, fontSize: 12)),
          ] else ...<Widget>[
            const SizedBox(height: 6),
            Text('Off. Set reminders to get notifications with actions.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }
}

class _TagsCard extends StatelessWidget {
  const _TagsCard({required this.tags, required this.selectedTagIds, required this.onAddTag, required this.onToggle});

  final List<TagModel> tags;
  final Set<String> selectedTagIds;
  final VoidCallback onAddTag;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      accent: scheme.secondary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Global Tags', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              IconButton(onPressed: onAddTag, icon: const Icon(Icons.add_circle_outline_rounded)),
            ],
          ),
          const SizedBox(height: 10),
          if (tags.isEmpty)
            Text('No global tags yet. Add your first tag.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: tags.map((t) {
                final selected = selectedTagIds.contains(t.id);
                return TagChip(tag: t, selected: selected, onTap: () => onToggle(t.id));
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _AttachmentsCard extends StatelessWidget {
  const _AttachmentsCard({required this.attachments, required this.onAddImage, required this.onAddVoice, required this.onRemove});

  final List<EntryAttachment> attachments;
  final VoidCallback onAddImage;
  final VoidCallback onAddVoice;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.vividViolet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Attachments', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              IconButton(onPressed: onAddImage, icon: const Icon(Icons.image_rounded)),
              IconButton(onPressed: onAddVoice, icon: const Icon(Icons.mic_rounded)),
            ],
          ),
          const SizedBox(height: 10),
          if (attachments.isEmpty)
            Text('No attachments.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700))
          else
            Column(
              children: attachments.map((a) {
                final icon = a.type == 'voice' ? Icons.graphic_eq_rounded : Icons.image_rounded;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon),
                  title: Text(a.type.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text(a.path, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(onPressed: () => onRemove(a.id), icon: const Icon(Icons.close_rounded)),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.geoTag, required this.onPick, required this.onClear});

  final GeoTag? geoTag;
  final Future<void> Function() onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Geolocation Tag', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              IconButton(onPressed: onPick, icon: const Icon(Icons.my_location_rounded)),
              IconButton(onPressed: onClear, icon: const Icon(Icons.close_rounded)),
            ],
          ),
          const SizedBox(height: 10),
          if (geoTag == null)
            Text('No location attached.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700))
          else
            Text(
              'Lat ${geoTag!.latitude.toStringAsFixed(5)}, Lng ${geoTag!.longitude.toStringAsFixed(5)}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
        ],
      ),
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.controller, required this.preview, required this.onTogglePreview});

  final TextEditingController controller;
  final bool preview;
  final VoidCallback onTogglePreview;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      accent: AppColors.electricCyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Quick Notes (Markdown)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const Spacer(),
              IconButton(
                tooltip: preview ? 'Edit' : 'Preview',
                onPressed: onTogglePreview,
                icon: Icon(preview ? Icons.edit_rounded : Icons.preview_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!preview)
            TextField(
              controller: controller,
              minLines: 5,
              maxLines: 12,
              decoration: const InputDecoration(
                hintText: 'Supports **bold**, *italic*, lists, and headings.\\n\\n- Bullet\\n- Bullet\\n\\n# Heading',
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withAlpha(26)),
              ),
              child: MarkdownBody(data: controller.text.trim().isEmpty ? 'Nothing to preview.' : controller.text),
            ),
        ],
      ),
    );
  }
}
