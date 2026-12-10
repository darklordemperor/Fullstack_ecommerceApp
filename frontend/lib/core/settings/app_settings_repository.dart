import 'package:material_ui/material_ui.dart';

/// The user's display preferences.
class AppSettingsState {
  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.languageCode = 'en',
  });

  final ThemeMode themeMode;
  final String languageCode;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? languageCode,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
    );
  }
}

/// Loads and saves [AppSettingsState] on the device.
abstract interface class AppSettingsRepository {
  Future<AppSettingsState> load();

  Future<void> save(AppSettingsState settings);
}
