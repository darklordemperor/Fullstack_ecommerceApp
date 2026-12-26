import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/checkout_address_section.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Sends an order somewhere else while the shop has not started packing it.
class ChangeOrderAddressButton extends ConsumerWidget {
  const ChangeOrderAddressButton({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(orderAddressChangeProvider(orderId));
    return TextButton.icon(
      key: AppWidgetKeys.orderChangeAddressButton,
      onPressed: busy
          ? null
          : () => chooseAddress(
              context,
              selectedId: '',
              onSelected: (addressId) => _change(context, ref, addressId),
            ),
      icon: const Icon(Icons.edit_location_alt_outlined),
      label: Text(context.l10n.orderChangeAddress),
    );
  }

  Future<void> _change(BuildContext context, WidgetRef ref, String addressId) async {
    final messenger = ref.read(appMessengerProvider);
    try {
      await ref.read(orderAddressChangeProvider(orderId).notifier).change(addressId);
      if (context.mounted) messenger.show(context, context.l10n.orderAddressChanged);
    } catch (error) {
      if (context.mounted) messenger.show(context, friendlyError(error, context.l10n));
    }
  }
}
