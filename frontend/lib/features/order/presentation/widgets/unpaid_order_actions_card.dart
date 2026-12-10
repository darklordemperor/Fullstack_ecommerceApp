import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Pay-again and cancel for an order still awaiting payment. The reservation
/// card beside it shows how long the stock stays reserved.
class UnpaidOrderActionsCard extends ConsumerWidget {
  const UnpaidOrderActionsCard({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final running = ref.watch(unpaidOrderActionsProvider(orderId));
    // Watched here, not only read on tap: the cancel dialog warns when the
    // checkout holds several orders, even if no other card loaded the status.
    final orderCount = ref.watch(
      customerCheckoutStatusProvider(orderId)
          .select((status) => status.value?.orderIds.length ?? 1),
    );
    const spinner = SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.schedule_outlined),
                AppSpace.gapSm,
                Expanded(
                  child: Text(
                    l10n.unpaidOrderTitle,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            AppSpace.gapSm,
            Text(l10n.unpaidOrderBody),
            AppSpace.gapMd,
            FilledButton.icon(
              key: AppWidgetKeys.orderPayAgainButton,
              onPressed: running == null ? () => _payAgain(context, ref) : null,
              icon: running == UnpaidOrderAction.payAgain
                  ? spinner
                  : const Icon(Icons.payment_outlined),
              label: Text(l10n.payAgainButton),
            ),
            AppSpace.gapSm,
            OutlinedButton.icon(
              key: AppWidgetKeys.orderCancelButton,
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(color: Theme.of(context).colorScheme.error),
              ),
              onPressed: running == null ? () => _cancel(context, ref, orderCount) : null,
              icon: running == UnpaidOrderAction.cancel
                  ? spinner
                  : const Icon(Icons.cancel_outlined),
              label: Text(l10n.cancelOrderButton),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _payAgain(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ref.read(appMessengerProvider).of(context);
    final actions = ref.read(unpaidOrderActionsProvider(orderId).notifier);
    try {
      final result = await actions.payAgain();
      _show(
        messenger,
        result == PayAgainResult.paid ? l10n.payAgainSucceeded : l10n.payAgainSheetClosed,
      );
    } on Exception catch (error) {
      _show(messenger, friendlyError(error));
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, int orderCount) async {
    final l10n = context.l10n;
    final messenger = ref.read(appMessengerProvider).of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'cancel-unpaid-order'),
      builder: (dialogContext) => AlertDialog(
        // Long Thai copy at large text sizes must scroll, not overflow.
        scrollable: true,
        title: Text(l10n.cancelOrderConfirmTitle),
        content: Text(
          [
            l10n.cancelOrderConfirmBody,
            if (orderCount > 1) l10n.cancelOrderConfirmMultiple(orderCount),
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancelOrderKeep),
          ),
          FilledButton(
            key: AppWidgetKeys.orderCancelConfirmButton,
            style: context.visuals.dangerButtonStyle,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.cancelOrderButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final actions = ref.read(unpaidOrderActionsProvider(orderId).notifier);
    try {
      _show(messenger, l10n.ordersCancelled(await actions.cancel()));
    } on Exception catch (error) {
      _show(messenger, friendlyError(error));
    }
  }

  void _show(AppMessages messenger, String message) {
    messenger.show(message);
  }
}
