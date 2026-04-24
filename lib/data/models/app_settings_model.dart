import 'package:flutter/material.dart';

enum AppThemeMode { dark, amoled, light, system }

class AppSettingsModel {
  const AppSettingsModel({
    this.userName = 'Explorer',
    this.profession = 'Custom',
    this.avatarPath,
    this.themeMode = AppThemeMode.dark,
    this.accentColorHex = '#00F5FF',
    this.onboardingCompleted = false,
    this.biometricEnabled = false,
    this.notificationsEnabled = true,
    this.dailyDigestTime = '08:00',
    this.overdueEscalationHours = 4,
    this.languageCode = 'en',
    this.moodModuleEnabled = false,
    this.stealthModeEnabled = false,
    this.decoyPin,
    this.secretPin,
    this.currentStreak = 0,
    this.lastEntryDateKey,
    this.xp = 0,
    this.level = 1,
  });

  final String userName;
  final String profession;
  final String? avatarPath;
  final AppThemeMode themeMode;
  final String accentColorHex;
  final bool onboardingCompleted;
  final bool biometricEnabled;
  final bool notificationsEnabled;
  final String dailyDigestTime;
  final int overdueEscalationHours;
  final String languageCode;
  final bool moodModuleEnabled;
  final bool stealthModeEnabled;
  final String? decoyPin;
  final String? secretPin;
  final int currentStreak;
  final String? lastEntryDateKey;
  final int xp;
  final int level;

  Locale get locale => Locale(languageCode);

  ThemeMode get materialThemeMode {
    switch (themeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.amoled:
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  Color get accentColor {
    final hex = accentColorHex.replaceAll('#', '');
    return Color(int.tryParse('FF$hex', radix: 16) ?? 0xFF00F5FF);
  }

  AppSettingsModel copyWith({
    String? userName,
    String? profession,
    String? avatarPath,
    bool clearAvatar = false,
    AppThemeMode? themeMode,
    String? accentColorHex,
    bool? onboardingCompleted,
    bool? biometricEnabled,
    bool? notificationsEnabled,
    String? dailyDigestTime,
    int? overdueEscalationHours,
    String? languageCode,
    bool? moodModuleEnabled,
    bool? stealthModeEnabled,
    String? decoyPin,
    bool clearDecoyPin = false,
    String? secretPin,
    bool clearSecretPin = false,
    int? currentStreak,
    String? lastEntryDateKey,
    bool clearLastEntryDateKey = false,
    int? xp,
    int? level,
  }) {
    return AppSettingsModel(
      userName: userName ?? this.userName,
      profession: profession ?? this.profession,
      avatarPath: clearAvatar ? null : avatarPath ?? this.avatarPath,
      themeMode: themeMode ?? this.themeMode,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      dailyDigestTime: dailyDigestTime ?? this.dailyDigestTime,
      overdueEscalationHours: overdueEscalationHours ?? this.overdueEscalationHours,
      languageCode: languageCode ?? this.languageCode,
      moodModuleEnabled: moodModuleEnabled ?? this.moodModuleEnabled,
      stealthModeEnabled: stealthModeEnabled ?? this.stealthModeEnabled,
      decoyPin: clearDecoyPin ? null : decoyPin ?? this.decoyPin,
      secretPin: clearSecretPin ? null : secretPin ?? this.secretPin,
      currentStreak: currentStreak ?? this.currentStreak,
      lastEntryDateKey: clearLastEntryDateKey ? null : lastEntryDateKey ?? this.lastEntryDateKey,
      xp: xp ?? this.xp,
      level: level ?? this.level,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'userName': userName,
      'profession': profession,
      'avatarPath': avatarPath,
      'themeMode': themeMode.name,
      'accentColorHex': accentColorHex,
      'onboardingCompleted': onboardingCompleted,
      'biometricEnabled': biometricEnabled,
      'notificationsEnabled': notificationsEnabled,
      'dailyDigestTime': dailyDigestTime,
      'overdueEscalationHours': overdueEscalationHours,
      'languageCode': languageCode,
      'moodModuleEnabled': moodModuleEnabled,
      'stealthModeEnabled': stealthModeEnabled,
      'decoyPin': decoyPin,
      'secretPin': secretPin,
      'currentStreak': currentStreak,
      'lastEntryDateKey': lastEntryDateKey,
      'xp': xp,
      'level': level,
    };
  }

  factory AppSettingsModel.fromJson(Map<dynamic, dynamic>? json) {
    final data = json ?? <dynamic, dynamic>{};
    return AppSettingsModel(
      userName: (data['userName'] ?? 'Explorer') as String,
      profession: (data['profession'] ?? 'Custom') as String,
      avatarPath: data['avatarPath'] as String?,
      themeMode: AppThemeMode.values.firstWhere(
        (e) => e.name == data['themeMode'],
        orElse: () => AppThemeMode.dark,
      ),
      accentColorHex: (data['accentColorHex'] ?? '#00F5FF') as String,
      onboardingCompleted: (data['onboardingCompleted'] ?? false) as bool,
      biometricEnabled: (data['biometricEnabled'] ?? false) as bool,
      notificationsEnabled: (data['notificationsEnabled'] ?? true) as bool,
      dailyDigestTime: (data['dailyDigestTime'] ?? '08:00') as String,
      overdueEscalationHours: (data['overdueEscalationHours'] ?? 4) as int,
      languageCode: (data['languageCode'] ?? 'en') as String,
      moodModuleEnabled: (data['moodModuleEnabled'] ?? false) as bool,
      stealthModeEnabled: (data['stealthModeEnabled'] ?? false) as bool,
      decoyPin: data['decoyPin'] as String?,
      secretPin: data['secretPin'] as String?,
      currentStreak: (data['currentStreak'] ?? 0) as int,
      lastEntryDateKey: data['lastEntryDateKey'] as String?,
      xp: (data['xp'] ?? 0) as int,
      level: (data['level'] ?? 1) as int,
    );
  }
}
