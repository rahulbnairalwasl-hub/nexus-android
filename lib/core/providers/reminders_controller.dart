import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/reminder_model.dart';
import '../../data/repositories/reminders_repository.dart';
import '../../data/repositories/sections_repository.dart';
import '../../shared/services/notification_service.dart';

class RemindersController extends StateNotifier<AsyncValue<List<ReminderModel>>> {
  RemindersController(this._repo, this._sectionsRepo, this._notifications) : super(const AsyncValue.loading()) {
    load();
  }

  final RemindersRepository _repo;
  final SectionsRepository _sectionsRepo;
  final NotificationService _notifications;

  Future<void> load() async {
    state = const AsyncValue.loading();
    try {
      state = AsyncValue.data(_repo.getAll());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> upsert(ReminderModel reminder, {required bool notificationsEnabled}) async {
    var updated = reminder;
    if (notificationsEnabled) {
      final sectionName = _sectionsRepo.getById(reminder.sectionId)?.name ?? 'Section';
      final id = await _notifications.scheduleReminder(updated, sectionName: sectionName);
      updated = updated.copyWith(notificationId: id);
    }
    await _repo.upsert(updated);
    await load();
  }

  Future<void> markCompleted(String id, bool completed) async {
    await _repo.markCompleted(id, completed);
    await load();
  }

  Future<void> delete(ReminderModel reminder) async {
    await _notifications.cancelByReminder(reminder);
    await _repo.delete(reminder.id);
    await load();
  }
}

