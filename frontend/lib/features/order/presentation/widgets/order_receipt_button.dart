import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Downloads a paid order's PDF receipt in the app's language and opens the
/// share sheet to save or send it.
class OrderReceiptButton extends ConsumerWidget {
  const OrderReceiptButton({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = orderReceiptDownloaderProvider(orderId);
    final downloading = ref.watch(provider).isLoading;
    ref.listen(provider, (_, next) {
      final error = next.error;
      if (!next.isLoading && error != null) {
        ref.read(appMessengerProvider).show(context, friendlyError(error));
      }
    });
    final language = Localizations.localeOf(context).languageCode == 'th' ? 'th' : 'en';
    return Builder(
      builder: (buttonContext) => OutlinedButton.icon(
        key: AppWidgetKeys.orderReceiptButton,
        onPressed: downloading
            ? null
            : () => ref
                .read(provider.notifier)
                .downloadAndShare(shareOriginForContext(buttonContext), language: language),
        icon: downloading
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.receipt_long_outlined),
        label: Text(context.l10n.downloadReceipt),
      ),
    );
  }
}
