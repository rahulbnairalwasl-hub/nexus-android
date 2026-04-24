import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../data/database/hive_boxes.dart';
import '../../data/models/app_settings_model.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/section_model.dart';
import '../../shared/services/export_service.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/neon_button.dart';
import '../sections/section_builder_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final settings = ref.watch(settingsControllerProvider);
    final settingsCtrl = ref.read(settingsControllerProvider.notifier);
    final sections = ref.watch(sectionsControllerProvider).valueOrNull ?? <SectionModel>[];
    final templates = sections.where((s) => s.savedAsTemplate).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Control Panel')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: <Widget>[
          GlassCard(
            accent: scheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Profile', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: scheme.primary.withAlpha(46),
                        child: settings.avatarPath == null ? Icon(Icons.person_rounded, color: scheme.primary) : null,
                        foregroundImage: settings.avatarPath == null ? null : FileImage(File(settings.avatarPath!)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(settings.userName, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 2),
                          Text(settings.profession, style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => _editName(settings, settingsCtrl), icon: const Icon(Icons.edit_rounded)),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: settings.profession,
                  items: const <String>['Salesperson', 'Field Agent', 'Consultant', 'Custom']
                      .map((p) => DropdownMenuItem<String>(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => v == null ? null : settingsCtrl.setProfession(v),
                  decoration: const InputDecoration(labelText: 'Profession'),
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
                Text('Theme & Accent', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                DropdownButtonFormField<AppThemeMode>(
                  value: settings.themeMode,
                  items: AppThemeMode.values.map((m) => DropdownMenuItem(value: m, child: Text(m.name))).toList(),
                  onChanged: (v) => v == null ? null : settingsCtrl.setThemeMode(v),
                  decoration: const InputDecoration(labelText: 'Theme'),
                ),
                const SizedBox(height: 10),
                Text('Accent Color', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AppConstants.neonAccents.map((hex) {
                    final c = Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
                    final selected = settings.accentColor.value == c.value;
                    return InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => settingsCtrl.setAccentColorHex(hex),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: c.withAlpha(56),
                          shape: BoxShape.circle,
                          border: Border.all(color: c.withOpacity(selected ? 0.8 : 0.4), width: selected ? 2 : 1),
                          boxShadow: <BoxShadow>[BoxShadow(color: c.withOpacity(selected ? 0.35 : 0.18), blurRadius: 18, offset: const Offset(0, 10))],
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
            accent: AppColors.neonCoral,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Notifications', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: settings.notificationsEnabled,
                  onChanged: (v) => settingsCtrl.setNotificationSettings(enabled: v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable Notifications'),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Daily Digest Time', style: TextStyle(fontWeight: FontWeight.w900)),
                  subtitle: Text(settings.dailyDigestTime),
                  trailing: const Icon(Icons.schedule_rounded),
                  onTap: () async {
                    final current = DateHelper.parseTime(settings.dailyDigestTime);
                    final t = await showTimePicker(context: context, initialTime: current);
                    if (t == null) return;
                    await settingsCtrl.setNotificationSettings(enabled: settings.notificationsEnabled, dailyDigestTime: DateHelper.timeToString(t));
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: settings.overdueEscalationHours,
                  items: const <int>[2, 4, 6, 12, 24].map((h) => DropdownMenuItem(value: h, child: Text('Re-notify every $h hours'))).toList(),
                  onChanged: (v) => v == null ? null : settingsCtrl.setNotificationSettings(enabled: settings.notificationsEnabled, overdueEscalationHours: v),
                  decoration: const InputDecoration(labelText: 'Overdue Escalation'),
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
                Text('Security', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: settings.biometricEnabled,
                  onChanged: (v) => settingsCtrl.setBiometricEnabled(v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Biometric Lock'),
                  subtitle: Text('Fingerprint / face unlock at launch', style: TextStyle(color: Colors.white.withAlpha(179))),
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: settings.stealthModeEnabled,
                  onChanged: (v) => settingsCtrl.setStealthMode(enabled: v),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Stealth Mode (Decoy PIN)'),
                  subtitle: Text('A decoy PIN opens an empty app.', style: TextStyle(color: Colors.white.withAlpha(179))),
                ),
                if (settings.stealthModeEnabled) ...<Widget>[
                  const SizedBox(height: 10),
                  NeonButton(
                    label: 'Set Decoy/Secret PIN',
                    icon: Icons.password_rounded,
                    accent: scheme.secondary,
                    onPressed: () => _setPins(settings, settingsCtrl),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.success,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Data & Backup', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                NeonButton(
                  label: 'Export All Sections (CSV)',
                  icon: Icons.backup_rounded,
                  accent: AppColors.success,
                  onPressed: () => _backupAll(sections),
                ),
                const SizedBox(height: 10),
                NeonButton(
                  label: 'Import Entries (CSV)',
                  icon: Icons.file_open_rounded,
                  accent: scheme.primary,
                  onPressed: _importCsv,
                ),
                const SizedBox(height: 10),
                NeonButton(
                  label: 'Delete All Local Data',
                  icon: Icons.delete_forever_rounded,
                  accent: scheme.error,
                  onPressed: _deleteAll,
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
                Text('Modules', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  value: settings.moodModuleEnabled,
                  onChanged: (v) => settingsCtrl.update(settings.copyWith(moodModuleEnabled: v)),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mood / Energy Log'),
                  subtitle: Text('Optional daily mood + energy tracking on the dashboard.', style: TextStyle(color: Colors.white.withAlpha(179))),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: AppColors.amberVip,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Section Templates', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                if (templates.isEmpty)
                  Text('No templates saved yet. Create a section and toggle “Save As Template”.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700))
                else
                  ...templates.map((t) {
                    final clone = SectionModel(
                      name: t.name,
                      emoji: t.emoji,
                      description: t.description,
                      colorHex: t.colorHex,
                      fields: t.fields,
                      pipelineEnabled: t.pipelineEnabled,
                      pipelineStages: t.pipelineStages,
                      savedAsTemplate: false,
                    );
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(backgroundColor: t.color.withAlpha(51), child: Text(t.name.substring(0, 1), style: TextStyle(color: t.color, fontWeight: FontWeight.w900))),
                      title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w900)),
                      subtitle: Text(t.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: Icon(Icons.chevron_right_rounded, color: Colors.white.withAlpha(153)),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SectionBuilderScreen(existing: clone))),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            accent: scheme.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Language', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: settings.languageCode,
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'ar', child: Text('Arabic (RTL)')),
                  ],
                  onChanged: (v) => v == null ? null : settingsCtrl.setLanguage(v),
                  decoration: const InputDecoration(labelText: 'Language'),
                ),
                const SizedBox(height: 10),
                Text('RTL layout will automatically apply for Arabic.', style: TextStyle(color: Colors.white.withAlpha(179), fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(AppSettingsModel settings, dynamic settingsCtrl) async {
    final c = TextEditingController(text: settings.userName);
    final name = await showDialog<String?>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Name'),
        content: TextField(controller: c, decoration: const InputDecoration(labelText: 'Name')),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(null), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(c.text), child: const Text('OK')),
        ],
      ),
    );
    c.dispose();
    if (name == null) return;
    await settingsCtrl.setUserName(name);
  }

  Future<void> _setPins(AppSettingsModel settings, dynamic settingsCtrl) async {
    final decoy = TextEditingController(text: settings.decoyPin ?? '');
    final secret = TextEditingController(text: settings.secretPin ?? '');
    final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Stealth Mode PINs'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(controller: decoy, decoration: const InputDecoration(labelText: 'Decoy PIN'), obscureText: true, keyboardType: TextInputType.number),
                const SizedBox(height: 10),
                TextField(controller: secret, decoration: const InputDecoration(labelText: 'Secret PIN'), obscureText: true, keyboardType: TextInputType.number),
              ],
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    await settingsCtrl.setStealthMode(enabled: true, decoyPin: decoy.text.trim(), secretPin: secret.text.trim());
    decoy.dispose();
    secret.dispose();
  }

  Future<void> _pickAvatar() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    await ref.read(settingsControllerProvider.notifier).setAvatarPath(file.path);
  }

  Future<void> _backupAll(List<SectionModel> sections) async {
    final entries = ref.read(entriesControllerProvider).valueOrNull ?? <EntryModel>[];
    final dir = await getApplicationDocumentsDirectory();
    final outDir = Directory('${dir.path}/nexus_backup_${DateTime.now().millisecondsSinceEpoch}');
    await outDir.create(recursive: true);

    for (final s in sections) {
      final sectionEntries = entries.where((e) => e.sectionId == s.id).toList();
      final file = await ExportService.instance.exportSectionToCsv(section: s, entries: sectionEntries);
      await file.copy('${outDir.path}/${s.name.replaceAll(' ', '_')}.csv');
    }

    await ExportService.instance.shareText('Backup created: ${outDir.path}', subject: 'NEXUS Backup Location');
  }

  Future<void> _importCsv() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const <String>['csv']);
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;
    final content = await File(path).readAsString();

    // This importer is intentionally conservative. It stores the CSV in backups and leaves mapping to the user.
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/nexus_import_${DateTime.now().millisecondsSinceEpoch}.csv');
    await file.writeAsString(content);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Imported file saved for mapping: ${file.path}')));
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete All Data?'),
            content: const Text('This permanently clears sections, entries, reminders, tags, moods, and achievements stored on this device.'),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
            ],
          ),
        ) ??
        false;
    if (!ok) return;

    await Future.wait(<Future<void>>[
      Hive.box<dynamic>(HiveBoxes.sections).clear(),
      Hive.box<dynamic>(HiveBoxes.entries).clear(),
      Hive.box<dynamic>(HiveBoxes.reminders).clear(),
      Hive.box<dynamic>(HiveBoxes.tags).clear(),
      Hive.box<dynamic>(HiveBoxes.moods).clear(),
      Hive.box<dynamic>(HiveBoxes.achievements).clear(),
    ]);

    await ref.read(sectionsControllerProvider.notifier).load();
    await ref.read(entriesControllerProvider.notifier).load();
    await ref.read(remindersControllerProvider.notifier).load();
    await ref.read(tagsControllerProvider.notifier).load();
    await ref.read(moodControllerProvider.notifier).load();
    await ref.read(achievementsControllerProvider.notifier).load();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All local data cleared.')));
  }
}
