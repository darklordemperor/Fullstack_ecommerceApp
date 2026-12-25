import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProductPurchaseBar extends ConsumerWidget {
  const ProductPurchaseBar({
    super.key,
    required this.sellerId,
    required this.enabled,
    required this.needsSelection,
    required this.onAdd,
    required this.onBuy,
  });

  final String sellerId;
  final bool enabled;
  final bool needsSelection;
  final VoidCallback onAdd;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Adding to the cart stays possible: the shop may be back before checkout.
    final (until, message) = ref.watch(
      productSellerSummaryProvider(sellerId).select(
        (summary) =>
            (summary.value?.profile.holidayUntil, summary.value?.profile.holidayMessage ?? ''),
      ),
    );
    final offline = ref.watch(offlineProvider);
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 22, offset: Offset(0, -8)),
          ],
        ),
        child: Column(
          mainAxisSize: .min,
          children: [
            if (until != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ShopHolidayBanner(until: until, message: message),
              ),
            if (needsSelection)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  context.l10n.chooseAnOptionToContinue,
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: .w800),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: AppWidgetKeys.productAddToCartButton,
                    onPressed: enabled && !offline ? onAdd : null,
                    child: Text(context.l10n.addToCart),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: enabled && !offline && until == null ? onBuy : null,
                    child: Text(context.l10n.buyNow),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
