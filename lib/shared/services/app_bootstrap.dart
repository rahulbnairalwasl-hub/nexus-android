import 'package:flutter/widgets.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../data/database/hive_database.dart';
import '../../data/database/hive_boxes.dart';
import '../../data/models/app_settings_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import 'notification_service.dart';
import 'settings_service.dart';

class BootstrapData {
  const BootstrapData({required this.settings});

  final AppSettingsModel settings;
}

class AppBootstrap {
  const AppBootstrap._();

  static Future<BootstrapData> bootstrap() async {
    WidgetsFlutterBinding.ensureInitialized();

    await SettingsService.instance.init();
    await HiveDatabase.instance.init();

    final settings = SettingsService.instance.load();

    tz.initializeTimeZones();
    try {
      final localTz = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTz));
    } catch (_) {
      // If timezone cannot be resolved, we still proceed with tz.local.
    }

    await NotificationService.instance.init();

    // Resync upcoming reminder schedules on app start (best-effort).
    if (settings.notificationsEnabled) {
      await _resyncReminders();
    }

    return BootstrapData(settings: settings);
  }

  static Future<void> _resyncReminders() async {
    try {
      final sectionsBox = HiveDatabase.instance.box(HiveBoxes.sections);
      final remindersBox = HiveDatabase.instance.box(HiveBoxes.reminders);

      final sectionNames = <String, String>{};
      for (final raw in sectionsBox.values.whereType<Map>()) {
        final s = SectionModel.fromJson(Map<dynamic, dynamic>.from(raw));
        sectionNames[s.id] = s.name;
      }

      final now = DateTime.now();
      for (final raw in remindersBox.values.whereType<Map>()) {
        final r = ReminderModel.fromJson(Map<dynamic, dynamic>.from(raw));
        if (r.completed) continue;
        if (r.scheduledAt.isBefore(now)) continue;
        final sectionName = sectionNames[r.sectionId] ?? 'Section';
        final id = await NotificationService.instance.scheduleReminder(r, sectionName: sectionName);
        if (r.notificationId != id) {
          await remindersBox.put(r.id, r.copyWith(notificationId: id).toJson());
        }
      }
    } catch (_) {
      // ignore
    }
  }
}
