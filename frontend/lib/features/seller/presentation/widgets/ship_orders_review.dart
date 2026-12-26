import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/order_shipping.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/ship_orders_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/product_import_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The end of an order's number, as the order lists show it.
String shortOrderId(String id) => id.length <= 8 ? id : id.substring(id.length - 8);

/// Why an order cannot be shipped, in the seller's words.
String shipOrderErrorText(ProductImportError error, AppLocalizations l10n) {
  final column = error.column == 'carrier' ? l10n.carrier : l10n.trackingNumber;
  return switch (error.code) {
    'unknown_order' => l10n.shipOrdersUnknown,
    'not_waiting' => l10n.shipOrdersNotWaiting,
    'duplicate_in_file' => l10n.shipOrdersDuplicate,
    'rounded_number' => l10n.shipOrdersRounded,
    'required' => l10n.shipOrdersRequired(column),
    'too_long' => l10n.shipOrdersTooLong(column),
    _ => l10n.productImportOther(column),
  };
}

/// What the check found or what was shipped: problems first, because they
/// need the seller, then the orders with their parcels.
class ShipOrdersReview extends ConsumerWidget {
  const ShipOrdersReview(this.result, {super.key});

  final ShipOrdersResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const .symmetric(horizontal: AppSpace.lg),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    result.checkedOnly
                        ? l10n.shipOrdersReady(result.orders.length)
                        : l10n.shipOrdersDone(result.shipped),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(shipOrdersProvider.notifier).edit(),
                  child: Text(l10n.shipOrdersBack),
                ),
                if (result.errors.isNotEmpty)
                  ProductImportProblem(l10n.shipOrdersRefused(result.refusedRows)),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: result.errors.length,
          itemBuilder: (context, index) {
            final error = result.errors[index];
            return ListTile(
              title: Text(shipOrderErrorText(error, l10n)),
              subtitle: Text(
                error.column == 'order_id' && error.value.isNotEmpty
                    ? l10n.joinedFacts(
                        l10n.productImportRow(error.row),
                        '#${shortOrderId(error.value)}',
                      )
                    : l10n.productImportRow(error.row),
              ),
            );
          },
        ),
        if (result.errors.isNotEmpty) const SliverToBoxAdapter(child: Divider()),
        SliverList.builder(
          itemCount: result.orders.length,
          itemBuilder: (context, index) {
            final order = result.orders[index];
            return ListTile(
              title: Text('#${shortOrderId(order.orderId)} · ${order.recipient}'),
              subtitle: Text(l10n.joinedFacts(order.carrier, order.trackingNumber)),
            );
          },
        ),
      ],
    );
  }
}
