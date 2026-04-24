import '../../core/utils/date_helper.dart';
import '../../data/models/app_settings_model.dart';

class GamificationService {
  const GamificationService._();

  static AppSettingsModel onEntryAdded(AppSettingsModel settings, {DateTime? when}) {
    final now = when ?? DateTime.now();
    final todayKey = DateHelper.dateKey(now);
    final yesterdayKey = DateHelper.dateKey(now.subtract(const Duration(days: 1)));

    var streak = settings.currentStreak;
    if (settings.lastEntryDateKey == todayKey) {
      // same day; no streak change
    } else if (settings.lastEntryDateKey == yesterdayKey) {
      streak = (streak + 1).clamp(1, 9999);
    } else {
      streak = 1;
    }

    final xp = settings.xp + 20;
    final level = 1 + (xp ~/ 500);

    return settings.copyWith(
      currentStreak: streak,
      lastEntryDateKey: todayKey,
      xp: xp,
      level: level,
    );
  }

  static AppSettingsModel onReminderCompleted(AppSettingsModel settings) {
    final xp = settings.xp + 10;
    final level = 1 + (xp ~/ 500);
    return settings.copyWith(xp: xp, level: level);
  }
}

