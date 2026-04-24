import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/app_settings_model.dart';

class SettingsService {
  SettingsService._();

  static final SettingsService instance = SettingsService._();

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  AppSettingsModel load() {
    final prefs = _prefs;
    if (prefs == null) return const AppSettingsModel();

    final raw = prefs.getString(AppConstants.settingsKey);
    if (raw == null || raw.trim().isEmpty) return const AppSettingsModel();

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettingsModel.fromJson(map);
    } catch (_) {
      return const AppSettingsModel();
    }
  }

  Future<void> save(AppSettingsModel settings) async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(AppConstants.settingsKey, jsonEncode(settings.toJson()));
  }
}

