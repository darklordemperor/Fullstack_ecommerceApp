import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the customer say that a shipped order arrived.
class OrderReceivedButton extends ConsumerWidget {
  const OrderReceivedButton({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(orderArrivalProvider(orderId)) || ref.watch(offlineProvider);
    return FilledButton.icon(
      key: AppWidgetKeys.orderReceivedButton,
      onPressed: busy ? null : () => _confirm(context, ref),
      icon: const Icon(Icons.inventory_rounded),
      label: Text(context.l10n.orderReceivedButton),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'confirm-order-received'),
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.orderReceivedTitle),
        content: Text(l10n.orderReceivedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.orderReceivedNotYet),
          ),
          FilledButton(
            key: AppWidgetKeys.orderReceivedConfirm,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.orderReceivedYes),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ref.read(appMessengerProvider);
    try {
      await ref.read(orderArrivalProvider(orderId).notifier).confirm();
      if (context.mounted) messenger.show(context, l10n.orderReceivedDone);
    } catch (error) {
      if (context.mounted) messenger.show(context, friendlyError(error, l10n));
    }
  }
}
