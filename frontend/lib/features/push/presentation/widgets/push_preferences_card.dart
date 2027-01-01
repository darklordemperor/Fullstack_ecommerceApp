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
      ..listen<int>(pushPreferencesSaverProvider.select((state) => state.savedSerial), (
        previous,
        next,
      ) {
        if (next <= (previous ?? 0)) return;
        ref.read(appMessengerProvider).show(context, l10n.pushSettingsSaved);
      })
      ..listen<int>(pushPreferencesSaverProvider.select((state) => state.errorSerial), (
        previous,
        next,
      ) {
        if (next <= (previous ?? 0)) return;
        final error = ref.read(pushPreferencesSaverProvider).lastError;
        ref
            .read(appMessengerProvider)
            .show(context, friendlyError(error ?? StateError('Save failed'), l10n));
      });

    void toggle(PushCategory category, {required bool enabled}) {
      unawaited(
        ref.read(pushPreferencesSaverProvider.notifier).setCategory(category, enabled: enabled),
      );
    }

    return AppInfoPanel(
      key: AppWidgetKeys.pushPreferencesCard,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(l10n.pushSettingsTitle, style: theme.textTheme.titleMedium),
          AppSpace.gapXs,
          Text(l10n.pushSettingsSubtitle, style: theme.textTheme.bodySmall),
          AppSpace.gapSm,
          switch (prefsAsync) {
            AsyncData(:final value) => Material(
              type: .transparency,
              child: Column(
                children: [
                  SwitchListTile(
                    key: AppWidgetKeys.pushPrefOrdersSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.orders,
                    onChanged: saving ? null : (enabled) => toggle(.orders, enabled: enabled),
                    title: Text(l10n.pushCategoryOrdersTitle),
                    subtitle: Text(l10n.pushCategoryOrdersBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.pushPrefStockAlertsSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.stockAlerts,
                    onChanged: saving ? null : (enabled) => toggle(.stockAlerts, enabled: enabled),
                    title: Text(l10n.pushCategoryStockAlertsTitle),
                    subtitle: Text(l10n.pushCategoryStockAlertsBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.pushPrefQuestionsSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.questions,
                    onChanged: saving ? null : (enabled) => toggle(.questions, enabled: enabled),
                    title: Text(l10n.pushCategoryQuestionsTitle),
                    subtitle: Text(l10n.pushCategoryQuestionsBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.pushPrefShopsSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.shops,
                    onChanged: saving ? null : (enabled) => toggle(.shops, enabled: enabled),
                    title: Text(l10n.pushCategoryShopsTitle),
                    subtitle: Text(l10n.pushCategoryShopsBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.pushPrefWishlistDealsSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.wishlistDeals,
                    onChanged: saving
                        ? null
                        : (enabled) => toggle(.wishlistDeals, enabled: enabled),
                    title: Text(l10n.pushCategoryWishlistDealsTitle),
                    subtitle: Text(l10n.pushCategoryWishlistDealsBody),
                  ),
                  const Divider(),
                  SwitchListTile(
                    key: AppWidgetKeys.orderEmailsSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.orderEmails,
                    onChanged: saving ? null : (enabled) => toggle(.orderEmails, enabled: enabled),
                    title: Text(l10n.orderEmailsTitle),
                    subtitle: Text(l10n.orderEmailsBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.reviewRemindersSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.reviewReminders,
                    onChanged: saving
                        ? null
                        : (enabled) => toggle(.reviewReminders, enabled: enabled),
                    title: Text(l10n.reviewRemindersTitle),
                    subtitle: Text(l10n.reviewRemindersBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.cartRemindersSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.cartReminders,
                    onChanged: saving
                        ? null
                        : (enabled) => toggle(.cartReminders, enabled: enabled),
                    title: Text(l10n.cartRemindersTitle),
                    subtitle: Text(l10n.cartRemindersBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.expiryRemindersSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.expiryReminders,
                    onChanged: saving
                        ? null
                        : (enabled) => toggle(.expiryReminders, enabled: enabled),
                    title: Text(l10n.expiryRemindersTitle),
                    subtitle: Text(l10n.expiryRemindersBody),
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.shopNewsSwitch,
                    contentPadding: EdgeInsets.zero,
                    value: value.shopNews,
                    onChanged: saving ? null : (enabled) => toggle(.shopNews, enabled: enabled),
                    title: Text(l10n.shopNewsSwitchTitle),
                    subtitle: Text(l10n.shopNewsSwitchBody),
                  ),
                ],
              ),
            ),
            AsyncError() => Column(
              crossAxisAlignment: .start,
              children: [
                Text(l10n.pushSettingsLoadFailed, style: TextStyle(color: theme.colorScheme.error)),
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
