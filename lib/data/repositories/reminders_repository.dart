import 'package:hive/hive.dart';

import '../database/hive_boxes.dart';
import '../models/reminder_model.dart';

class RemindersRepository {
  RemindersRepository(this._remindersBox);

  final Box<dynamic> _remindersBox;

  factory RemindersRepository.hive() => RemindersRepository(Hive.box<dynamic>(HiveBoxes.reminders));

  List<ReminderModel> getAll() {
    final items = _remindersBox.values
        .whereType<Map>()
        .map((e) => ReminderModel.fromJson(Map<dynamic, dynamic>.from(e)))
        .toList();
    items.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return items;
  }

  ReminderModel? getById(String id) {
    final raw = _remindersBox.get(id);
    if (raw is! Map) return null;
    return ReminderModel.fromJson(Map<dynamic, dynamic>.from(raw));
  }

  List<ReminderModel> byStatus(ReminderStatus status) {
    return getAll().where((r) => r.status == status).toList();
  }

  List<ReminderModel> dueWithin(Duration window) {
    final now = DateTime.now();
    return getAll()
        .where((r) => !r.completed)
        .where((r) => r.scheduledAt.isAfter(now))
        .where((r) => r.scheduledAt.isBefore(now.add(window)))
        .toList();
  }

  List<ReminderModel> today() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return getAll()
        .where((r) => !r.completed)
        .where((r) => r.scheduledAt.isAfter(start) && r.scheduledAt.isBefore(end))
        .toList();
  }

  Future<void> upsert(ReminderModel reminder) async {
    await _remindersBox.put(reminder.id, reminder.toJson());
  }

  Future<void> markCompleted(String id, bool completed) async {
    final existing = getById(id);
    if (existing == null) return;
    await upsert(existing.copyWith(completed: completed));
  }

  Future<void> delete(String id) async {
    await _remindersBox.delete(id);
  }
}

