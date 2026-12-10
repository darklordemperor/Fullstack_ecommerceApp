import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_preferences.dart';
import 'package:ecommerce_frontend/features/push/presentation/providers/push_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Per-category push notification switches backed by
/// `GET`/`PUT /users/me/notification-preferences`.
class PushPreferencesCard extends ConsumerWidget {
  const PushPreferencesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final prefsAsync = ref.watch(pushPreferencesControllerProvider);
    final saving = ref.watch(pushPreferencesSaverProvider.select((state) => state.saving));

    ref
      ..listen<int>(
        pushPreferencesSaverProvider.select((state) => state.savedSerial),
        (previous, next) {
          if (next <= (previous ?? 0)) return;
          ref.read(appMessengerProvider).show(context, l10n.pushSettingsSaved);
        },
      )
      ..listen<int>(
        pushPreferencesSaverProvider.select((state) => state.errorSerial),
        (previous, next) {
          if (next <= (previous ?? 0)) return;
          final error = ref.read(pushPreferencesSaverProvider).lastError;
          ref
              .read(appMessengerProvider)
              .show(context, friendlyError(error ?? StateError('Save failed')));
        },
      );

    void toggle(PushCategory category, {required bool enabled}) {
      unawaited(
        ref.read(pushPreferencesSaverProvider.notifier).setCategory(category, enabled: enabled),
      );
    }

    return AppInfoPanel(
      key: AppWidgetKeys.pushPreferencesCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.pushSettingsTitle, style: theme.textTheme.titleMedium),
          AppSpace.gapXs,
          Text(l10n.pushSettingsSubtitle, style: theme.textTheme.bodySmall),
          AppSpace.gapSm,
          switch (prefsAsync) {
            AsyncData(:final value) => Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    SwitchListTile(
                      key: AppWidgetKeys.pushPrefOrdersSwitch,
                      contentPadding: EdgeInsets.zero,
                      value: value.orders,
                      onChanged: saving
                          ? null
                          : (enabled) => toggle(PushCategory.orders, enabled: enabled),
                      title: Text(l10n.pushCategoryOrdersTitle),
                      subtitle: Text(l10n.pushCategoryOrdersBody),
                    ),
                    SwitchListTile(
                      key: AppWidgetKeys.pushPrefStockAlertsSwitch,
                      contentPadding: EdgeInsets.zero,
                      value: value.stockAlerts,
                      onChanged: saving
                          ? null
                          : (enabled) => toggle(PushCategory.stockAlerts, enabled: enabled),
                      title: Text(l10n.pushCategoryStockAlertsTitle),
                      subtitle: Text(l10n.pushCategoryStockAlertsBody),
                    ),
                    SwitchListTile(
                      key: AppWidgetKeys.pushPrefQuestionsSwitch,
                      contentPadding: EdgeInsets.zero,
                      value: value.questions,
                      onChanged: saving
                          ? null
                          : (enabled) => toggle(PushCategory.questions, enabled: enabled),
                      title: Text(l10n.pushCategoryQuestionsTitle),
                      subtitle: Text(l10n.pushCategoryQuestionsBody),
                    ),
                    SwitchListTile(
                      key: AppWidgetKeys.pushPrefShopsSwitch,
                      contentPadding: EdgeInsets.zero,
                      value: value.shops,
                      onChanged:
                          saving ? null : (enabled) => toggle(PushCategory.shops, enabled: enabled),
                      title: Text(l10n.pushCategoryShopsTitle),
                      subtitle: Text(l10n.pushCategoryShopsBody),
                    ),
                    SwitchListTile(
                      key: AppWidgetKeys.pushPrefWishlistDealsSwitch,
                      contentPadding: EdgeInsets.zero,
                      value: value.wishlistDeals,
                      onChanged: saving
                          ? null
                          : (enabled) => toggle(PushCategory.wishlistDeals, enabled: enabled),
                      title: Text(l10n.pushCategoryWishlistDealsTitle),
                      subtitle: Text(l10n.pushCategoryWishlistDealsBody),
                    ),
                  ],
                ),
              ),
            AsyncError() => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.pushSettingsLoadFailed,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  AppSpace.gapSm,
                  OutlinedButton(
                    onPressed: () => ref.invalidate(pushPreferencesControllerProvider),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            _ => const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpace.md),
                child: Center(child: CircularProgressIndicator()),
              ),
          },
        ],
      ),
    );
  }
}
