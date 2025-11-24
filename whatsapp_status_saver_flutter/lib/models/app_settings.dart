enum AppThemeMode {
  system,
  light,
  dark,
}

class AppSettings {
  final AppThemeMode themeMode;
  final bool autoSaveEnabled;

  const AppSettings({
    required this.themeMode,
    required this.autoSaveEnabled,
  });

  factory AppSettings.initial() {
    return const AppSettings(
      themeMode: AppThemeMode.system,
      autoSaveEnabled: false,
    );
  }

  AppSettings copyWith({
    AppThemeMode? themeMode,
    bool? autoSaveEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      autoSaveEnabled: autoSaveEnabled ?? this.autoSaveEnabled,
    );
  }
}