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
  var _revision = 0;

  @override
  AppSettingsState build() {
    unawaited(_restore());
    return const AppSettingsState();
  }

  Future<void> _restore() async {
    final revision = _revision;
    try {
      final restored = await ref.read(appSettingsRepositoryProvider).load();
      if (revision != _revision) return;
      state = restored;
      AppLanguage.currentCode = restored.languageCode;
    } catch (_) {
      // Keep safe defaults when local preference storage is unavailable.
    }
  }

  Future<void> toggleTheme() async {
    _revision++;
    state = state.copyWith(
      themeMode: state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
    await _persist();
  }

  Future<void> toggleLanguage() async {
    _revision++;
    state = state.copyWith(languageCode: state.languageCode == 'en' ? 'th' : 'en');
    AppLanguage.currentCode = state.languageCode;
    await _persist();
  }

  Future<void> _persist() async {
    try {
      await ref.read(appSettingsRepositoryProvider).save(state);
    } catch (_) {
      // The selected setting remains active for this session and can be saved
      // on the next change if storage becomes available again.
    }
  }
}

abstract final class AppLanguage {
  static String currentCode = 'en';
  static bool get isThai => currentCode == 'th';
}

bool isThai(WidgetRef ref) => ref.watch(appSettingsProvider).languageCode == 'th';

String moneyLocale(WidgetRef ref) => isThai(ref) ? 'th_TH' : 'en_US';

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
