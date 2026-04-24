import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/achievement_model.dart';
import '../../data/models/app_settings_model.dart';
import '../../data/models/entry_model.dart';
import '../../data/models/mood_log_model.dart';
import '../../data/models/reminder_model.dart';
import '../../data/models/section_model.dart';
import '../../data/models/tag_model.dart';
import '../../data/repositories/achievements_repository.dart';
import '../../data/repositories/entries_repository.dart';
import '../../data/repositories/mood_repository.dart';
import '../../data/repositories/reminders_repository.dart';
import '../../data/repositories/sections_repository.dart';
import '../../data/repositories/tags_repository.dart';
import '../../shared/services/gemini_service.dart';
import '../../shared/services/notification_service.dart';
import '../../shared/services/settings_service.dart';
import 'achievements_controller.dart';
import 'entries_controller.dart';
import 'mood_controller.dart';
import 'reminders_controller.dart';
import 'sections_controller.dart';
import 'settings_controller.dart';
import 'tags_controller.dart';

final initialSettingsProvider = Provider<AppSettingsModel>((ref) => const AppSettingsModel());

final settingsServiceProvider = Provider<SettingsService>((ref) => SettingsService.instance);
final notificationServiceProvider = Provider<NotificationService>((ref) => NotificationService.instance);
final geminiServiceProvider = Provider<GeminiService>((ref) => GeminiService.instance);

final settingsControllerProvider = StateNotifierProvider<SettingsController, AppSettingsModel>((ref) {
  final initial = ref.watch(initialSettingsProvider);
  final svc = ref.watch(settingsServiceProvider);
  return SettingsController(svc, initial);
});

final sectionsRepositoryProvider = Provider<SectionsRepository>((ref) => SectionsRepository.hive());
final entriesRepositoryProvider = Provider<EntriesRepository>((ref) => EntriesRepository.hive());
final remindersRepositoryProvider = Provider<RemindersRepository>((ref) => RemindersRepository.hive());
final tagsRepositoryProvider = Provider<TagsRepository>((ref) => TagsRepository.hive());
final moodRepositoryProvider = Provider<MoodRepository>((ref) => MoodRepository.hive());
final achievementsRepositoryProvider = Provider<AchievementsRepository>((ref) => AchievementsRepository.hive());

final sectionsControllerProvider = StateNotifierProvider<SectionsController, AsyncValue<List<SectionModel>>>((ref) {
  final repo = ref.watch(sectionsRepositoryProvider);
  return SectionsController(repo);
});

final entriesControllerProvider = StateNotifierProvider<EntriesController, AsyncValue<List<EntryModel>>>((ref) {
  final repo = ref.watch(entriesRepositoryProvider);
  return EntriesController(repo);
});

final tagsControllerProvider = StateNotifierProvider<TagsController, AsyncValue<List<TagModel>>>((ref) {
  final repo = ref.watch(tagsRepositoryProvider);
  return TagsController(repo);
});

final remindersControllerProvider = StateNotifierProvider<RemindersController, AsyncValue<List<ReminderModel>>>((ref) {
  final repo = ref.watch(remindersRepositoryProvider);
  final sectionsRepo = ref.watch(sectionsRepositoryProvider);
  final notifications = ref.watch(notificationServiceProvider);
  return RemindersController(repo, sectionsRepo, notifications);
});

final moodControllerProvider = StateNotifierProvider<MoodController, AsyncValue<List<MoodLogModel>>>((ref) {
  final repo = ref.watch(moodRepositoryProvider);
  return MoodController(repo);
});

final achievementsControllerProvider =
    StateNotifierProvider<AchievementsController, AsyncValue<List<AchievementModel>>>((ref) {
  final repo = ref.watch(achievementsRepositoryProvider);
  return AchievementsController(repo);
});
