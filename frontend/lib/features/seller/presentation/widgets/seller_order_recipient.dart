import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Who and where a seller ships an order to, with a button that copies the
/// delivery details for a shipping label.
class SellerOrderRecipient extends StatelessWidget {
  const SellerOrderRecipient({
    required this.recipient,
    required this.phone,
    required this.address,
    super.key,
  });

  final String recipient;
  final String phone;
  final String address;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final details = [recipient, phone, address].where((part) => part.isNotEmpty).join('\n');
    if (details.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.sellerShipTo, style: theme.textTheme.labelLarge),
            if (recipient.isNotEmpty)
              Text(recipient, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (phone.isNotEmpty) Text(phone),
            if (address.isNotEmpty) Text(address),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () async {
                  final messenger = const AppMessenger().of(context);
                  await Clipboard.setData(ClipboardData(text: details));
                  messenger.show(l10n.deliveryDetailsCopied);
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(l10n.copyDeliveryDetails),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
