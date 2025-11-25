import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../services/settings_service.dart';

final settingsServiceProvider = Provider<SettingsService>(
  (ref) => SettingsService(),
);

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  final service = ref.read(settingsServiceProvider);
  return SettingsNotifier(service);
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier(this._service) : super(AppSettings.initial()) {
    _load();
  }

  final SettingsService _service;

  Future<void> _load() async {
    final loaded = await _service.loadSettings();
    state = loaded;
  }

  void setThemeMode(AppThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _service.saveThemeMode(mode);
  }

  void setAutoSaveEnabled(bool enabled) {
    state = state.copyWith(autoSaveEnabled: enabled);
    _service.saveAutoSaveEnabled(enabled);
  }
}