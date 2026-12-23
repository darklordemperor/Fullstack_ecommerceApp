import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/settings/app_settings_repository.dart';
import 'package:ecommerce_frontend/core/storage/app_settings_local_datasource.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:ecommerce_frontend/core/settings/app_settings_repository.dart';
export 'package:ecommerce_frontend/core/storage/app_settings_local_datasource.dart'
    show AppSettingsLocalDatasource, appSettingsRepositoryProvider;

part 'app_settings.g.dart';

@Riverpod(keepAlive: true)
class AppSettings extends _$AppSettings {
  int _revision = 0;

  @override
  AppSettingsState build() {
    unawaited(_restore());
    return const AppSettingsState();
  }

  Future<void> _restore() async {
    final revision = _revision;
    try {
      final restored = await ref.read(appSettingsRepositoryProvider).load();
      if (!ref.mounted || revision != _revision) return;
      state = restored;
    } catch (error) {
      // Keep safe defaults when local preference storage is unavailable.
      debugPrint('Settings not restored: $error');
    }
  }

  Future<void> toggleTheme() async {
    _revision++;
    state = state.copyWith(themeMode: state.themeMode == .dark ? .light : .dark);
    await _persist();
  }

  Future<void> toggleLanguage() async {
    _revision++;
    state = state.copyWith(languageCode: state.languageCode == 'en' ? 'th' : 'en');
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await ref.read(appSettingsRepositoryProvider).save(state);
    } catch (error) {
      // The selected setting remains active for this session and can be saved
      // on the next change if storage becomes available again.
      debugPrint('Settings not saved: $error');
    }
  }
}

/// The locale for amounts and dates in the chosen language.
@riverpod
String moneyLocale(Ref ref) =>
    ref.watch(appSettingsProvider.select((settings) => settings.languageCode)) == 'th'
    ? 'th_TH'
    : 'en_US';

// Display labels for API values. Unknown values fall back to the raw value.
String categoryLabel(BuildContext context, String category) => context.l10n.categoryName(category);

String genderLabel(BuildContext context, String gender) => context.l10n.genderName(gender);

String roleLabel(BuildContext context, String role) => context.l10n.roleName(role);

String sellerStatusLabel(BuildContext context, String status) =>
    context.l10n.sellerStatusName(status);

String orderStatusLabel(BuildContext context, String status) =>
    context.l10n.orderStatusName(status);

String paymentStatusLabel(BuildContext context, String status) =>
    context.l10n.paymentStatusName(status);
