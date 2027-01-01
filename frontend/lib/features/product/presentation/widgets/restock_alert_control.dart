import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// "Notify me" for a sold-out product: guests are sent to sign in, signed-in
/// customers start or stop waiting for it to be back in stock.
class RestockAlertControl extends ConsumerWidget {
  const RestockAlertControl({super.key, required this.productId, required this.onSignInRequired});

  final String productId;
  final VoidCallback onSignInRequired;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    if (!loggedIn) {
      return FilledButton.tonalIcon(
        key: AppWidgetKeys.productRestockNotifyButton,
        onPressed: onSignInRequired,
        icon: const Icon(Icons.notifications_active_outlined),
        label: Text(l10n.restockAlertNotifyMe),
      );
    }
    final status = ref.watch(restockAlertStatusProvider(productId).select((state) => state.value));
    final busy = ref.watch(
      growthMutationProvider.select((state) => state.isRunning(.restockAlert)),
    );
    void toggle({required bool subscribed}) => unawaited(
      ref
          .read(growthMutationProvider.notifier)
          .toggleRestockAlert(productId, subscribed: subscribed),
    );
    return switch (status) {
      true => Row(
        children: [
          Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary),
          AppSpace.gapMd,
          Expanded(
            child: Text(l10n.restockAlertSubscribed, style: const TextStyle(fontWeight: .w700)),
          ),
          TextButton(
            key: AppWidgetKeys.productRestockCancelButton,
            onPressed: busy ? null : () => toggle(subscribed: true),
            child: Text(l10n.restockAlertCancel),
          ),
        ],
      ),
      final subscribed => FilledButton.tonalIcon(
        key: AppWidgetKeys.productRestockNotifyButton,
        // Disabled until the status is known and while a change is saving.
        onPressed: subscribed == null || busy ? null : () => toggle(subscribed: false),
        icon: const Icon(Icons.notifications_active_outlined),
        label: Text(l10n.restockAlertNotifyMe),
      ),
    };
  }
}
