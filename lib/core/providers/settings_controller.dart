import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_helper.dart';
import '../../data/models/app_settings_model.dart';
import '../../shared/services/notification_service.dart';
import '../../shared/services/settings_service.dart';

class SettingsController extends StateNotifier<AppSettingsModel> {
  SettingsController(this._svc, AppSettingsModel initial) : super(initial);

  final SettingsService _svc;

  Future<void> update(AppSettingsModel next) async {
    state = next;
    await _svc.save(state);
  }

  Future<void> setUserName(String name) => update(state.copyWith(userName: name.trim().isEmpty ? state.userName : name.trim()));
  Future<void> setProfession(String profession) => update(state.copyWith(profession: profession));
  Future<void> setLanguage(String code) => update(state.copyWith(languageCode: code));
  Future<void> setAccentColorHex(String hex) => update(state.copyWith(accentColorHex: hex));
  Future<void> setThemeMode(AppThemeMode mode) => update(state.copyWith(themeMode: mode));
  Future<void> setOnboardingCompleted(bool value) => update(state.copyWith(onboardingCompleted: value));
  Future<void> setBiometricEnabled(bool value) => update(state.copyWith(biometricEnabled: value));

  Future<void> setNotificationSettings({
    required bool enabled,
    String? dailyDigestTime,
    int? overdueEscalationHours,
  }) async {
    final updated = state.copyWith(
      notificationsEnabled: enabled,
      dailyDigestTime: dailyDigestTime,
      overdueEscalationHours: overdueEscalationHours,
    );
    await update(updated);

    if (!enabled) return;
    final time = DateHelper.parseTime(updated.dailyDigestTime);
    await NotificationService.instance.scheduleDailyDigest(
      id: 99001,
      time: time,
      message: 'Your NEXUS morning briefing is ready. Tap to open.',
    );
  }

  Future<void> setStealthMode({required bool enabled, String? decoyPin, String? secretPin}) async {
    await update(
      state.copyWith(
        stealthModeEnabled: enabled,
        decoyPin: decoyPin,
        secretPin: secretPin,
      ),
    );
  }

  Future<void> setAvatarPath(String? path) async {
    await update(path == null ? state.copyWith(clearAvatar: true) : state.copyWith(avatarPath: path));
  }
}
