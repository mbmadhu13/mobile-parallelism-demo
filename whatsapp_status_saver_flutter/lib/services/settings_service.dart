import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

/// Persists app-wide settings such as theme and auto-download toggle.
class SettingsService {
  static const _keyThemeMode = 'settings_theme_mode';
  static const _keyAutoSave = 'settings_auto_save_viewed_statuses';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    final themeIndex = prefs.getInt(_keyThemeMode);
    final autoSave = prefs.getBool(_keyAutoSave) ?? false;

    final themeMode = themeIndex != null &&
            themeIndex >= 0 &&
            themeIndex < AppThemeMode.values.length
        ? AppThemeMode.values[themeIndex]
        : AppThemeMode.system;

    return AppSettings(
      themeMode: themeMode,
      autoSaveEnabled: autoSave,
    );
  }

  Future<void> saveThemeMode(AppThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyThemeMode, mode.index);
  }

  Future<void> saveAutoSaveEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAutoSave, enabled);
  }
}