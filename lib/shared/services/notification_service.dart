import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../data/database/hive_database.dart';
import '../../data/models/reminder_model.dart';

class NotificationPayload {
  const NotificationPayload({required this.reminderId, required this.entryId, required this.sectionId});

  final String reminderId;
  final String entryId;
  final String sectionId;

  String toJsonString() => jsonEncode(<String, dynamic>{
        'reminderId': reminderId,
        'entryId': entryId,
        'sectionId': sectionId,
      });

  factory NotificationPayload.fromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return NotificationPayload(
      reminderId: (map['reminderId'] ?? '').toString(),
      entryId: (map['entryId'] ?? '').toString(),
      sectionId: (map['sectionId'] ?? '').toString(),
    );
  }
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: _onNotificationResponse,
    );

    await _createDefaultChannel();
  }

  Future<void> _createDefaultChannel() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    const channel = AndroidNotificationChannel(
      'nexus_reminders',
      'NEXUS Reminders',
      description: 'Entry reminders and follow-ups',
      importance: Importance.max,
    );
    await android.createNotificationChannel(channel);
  }

  Future<void> ensureSectionChannel({required String id, required String name}) async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    final channel = AndroidNotificationChannel(
      'section_$id',
      'Section: $name',
      description: 'Reminders for $name',
      importance: Importance.max,
    );
    await android.createNotificationChannel(channel);
  }

  Future<int> scheduleReminder(ReminderModel reminder, {required String sectionName}) async {
    final notificationId = reminder.notificationId ?? _deriveId(reminder.id);
    await ensureSectionChannel(id: reminder.sectionId, name: sectionName);

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'section_${reminder.sectionId}',
        'Section: $sectionName',
        channelDescription: 'Reminders for $sectionName',
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        actions: <AndroidNotificationAction>[
          const AndroidNotificationAction('DONE', 'Mark Done', showsUserInterface: false),
          const AndroidNotificationAction('SNOOZE_15M', 'Snooze 15m', showsUserInterface: true),
          const AndroidNotificationAction('SNOOZE_1H', 'Snooze 1h', showsUserInterface: true),
          const AndroidNotificationAction('SNOOZE_3H', 'Snooze 3h', showsUserInterface: true),
          const AndroidNotificationAction('SNOOZE_1D', 'Tomorrow', showsUserInterface: true),
          const AndroidNotificationAction('SNOOZE_1W', 'Next week', showsUserInterface: true),
          const AndroidNotificationAction('OPEN', 'Open', showsUserInterface: true),
        ],
      ),
    );

    await _plugin.zonedSchedule(
      notificationId,
      'NEXUS Reminder',
      reminder.message,
      tz.TZDateTime.from(reminder.scheduledAt, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      payload: NotificationPayload(
        reminderId: reminder.id,
        entryId: reminder.entryId,
        sectionId: reminder.sectionId,
      ).toJsonString(),
    );

    return notificationId;
  }

  Future<void> cancel(int id) => _plugin.cancel(id);

  Future<void> cancelByReminder(ReminderModel reminder) async {
    final id = reminder.notificationId;
    if (id == null) return;
    await cancel(id);
  }

  Future<void> scheduleDailyDigest({
    required int id,
    required TimeOfDay time,
    required String message,
  }) async {
    final scheduled = _nextInstanceOfTime(time);
    final details = const NotificationDetails(
      android: AndroidNotificationDetails(
        'nexus_reminders',
        'NEXUS Reminders',
        channelDescription: 'Entry reminders and follow-ups',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
    );

    await _plugin.zonedSchedule(
      id,
      'NEXUS Morning Briefing',
      message,
      scheduled,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: jsonEncode(<String, dynamic>{'type': 'digest'}),
    );
  }

  tz.TZDateTime _nextInstanceOfTime(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static int _deriveId(String input) {
    return input.hashCode & 0x7fffffff;
  }

  @pragma('vm:entry-point')
  static Future<void> _onNotificationResponse(NotificationResponse response) async {
    final action = response.actionId ?? '';
    final payload = response.payload ?? '';
    if (payload.trim().isEmpty) return;

    if (payload.contains('\"type\":\"digest\"')) {
      // Digest taps are handled by the app routing once opened.
      return;
    }

    NotificationPayload parsed;
    try {
      parsed = NotificationPayload.fromJsonString(payload);
    } catch (_) {
      return;
    }

    // Use Hive directly here (no providers in background isolate).
    try {
      await HiveDatabase.instance.init();
    } catch (_) {}

    final remindersBox = HiveDatabase.instance.box('reminders_box');
    final raw = remindersBox.get(parsed.reminderId);
    if (raw is! Map) return;
    final reminder = ReminderModel.fromJson(Map<String, dynamic>.from(raw));

    if (action == 'DONE') {
      final updated = reminder.copyWith(completed: true, lastTriggeredAt: DateTime.now());
      await remindersBox.put(updated.id, updated.toJson());
      return;
    }

    if (action == 'SNOOZE_1H') {
      final newTime = DateTime.now().add(const Duration(hours: 1));
      final updated = reminder.copyWith(scheduledAt: newTime, lastTriggeredAt: DateTime.now());
      await remindersBox.put(updated.id, updated.toJson());
      return;
    }

    if (action == 'SNOOZE_15M') {
      final newTime = DateTime.now().add(const Duration(minutes: 15));
      final updated = reminder.copyWith(scheduledAt: newTime, lastTriggeredAt: DateTime.now());
      await remindersBox.put(updated.id, updated.toJson());
      return;
    }

    if (action == 'SNOOZE_3H') {
      final newTime = DateTime.now().add(const Duration(hours: 3));
      final updated = reminder.copyWith(scheduledAt: newTime, lastTriggeredAt: DateTime.now());
      await remindersBox.put(updated.id, updated.toJson());
      return;
    }

    if (action == 'SNOOZE_1D') {
      final newTime = DateTime.now().add(const Duration(days: 1));
      final updated = reminder.copyWith(scheduledAt: newTime, lastTriggeredAt: DateTime.now());
      await remindersBox.put(updated.id, updated.toJson());
      return;
    }

    if (action == 'SNOOZE_1W') {
      final newTime = DateTime.now().add(const Duration(days: 7));
      final updated = reminder.copyWith(scheduledAt: newTime, lastTriggeredAt: DateTime.now());
      await remindersBox.put(updated.id, updated.toJson());
      return;
    }
  }
}
