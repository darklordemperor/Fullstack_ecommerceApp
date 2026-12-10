import 'package:ecommerce_frontend/core/settings/app_settings_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'app_settings_local_datasource.g.dart';

const _themeModeKey = 'app_theme_mode';
const _languageCodeKey = 'app_language_code';

/// Keeps the display preferences in SharedPreferences.
class AppSettingsLocalDatasource implements AppSettingsRepository {
  @override
  Future<AppSettingsState> load() async {
    final preferences = await SharedPreferences.getInstance();
    final themeName = preferences.getString(_themeModeKey);
    final languageCode = preferences.getString(_languageCodeKey);
    return AppSettingsState(
      themeMode: themeName == ThemeMode.dark.name ? ThemeMode.dark : ThemeMode.light,
      languageCode: languageCode == 'th' ? 'th' : 'en',
    );
  }

  @override
  Future<void> save(AppSettingsState settings) async {
    final preferences = await SharedPreferences.getInstance();
    await Future.wait([
      preferences.setString(_themeModeKey, settings.themeMode.name),
      preferences.setString(_languageCodeKey, settings.languageCode),
    ]);
  }
}

@Riverpod(keepAlive: true)
AppSettingsRepository appSettingsRepository(Ref ref) => AppSettingsLocalDatasource();
