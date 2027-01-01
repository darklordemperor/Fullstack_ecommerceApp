import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/text_extensions.dart';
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

  Future<void> _copy(BuildContext context, String details) async {
    final messenger = const AppMessenger().of(context);
    final copied = context.l10n.deliveryDetailsCopied;
    try {
      await Clipboard.setData(ClipboardData(text: details));
      messenger.show(copied);
    } on PlatformException catch (error) {
      debugPrint('Delivery details not copied: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final details = [recipient, phone, address].joinFilled('\n');
    if (details.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.all(.circular(8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.sm),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(l10n.sellerShipTo, style: theme.textTheme.labelLarge),
            if (recipient.isNotEmpty) Text(recipient, style: const TextStyle(fontWeight: .w700)),
            if (phone.isNotEmpty) Text(phone),
            if (address.isNotEmpty) Text(address),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () => unawaited(_copy(context, details)),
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
