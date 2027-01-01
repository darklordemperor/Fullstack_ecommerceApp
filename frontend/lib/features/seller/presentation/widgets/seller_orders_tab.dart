import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/cancel_order_dialog.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/order_filter_bar.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/orders_empty.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/order_file_buttons.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/parcel_carrier_field.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_order_recipient.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/ship_by_line.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_cancel_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The shop's orders, with a search, status filter and the parcel steps.
class SellerOrdersTab extends ConsumerWidget {
  const SellerOrdersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final orders = ref.watch(sellerOrdersProvider);
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: OrderFilterBar(side: .shop)),
        orders.when(
          loading: () => const SliverFillRemaining(child: AppSkeletonList()),
          error: (e, _) => SliverToBoxAdapter(
            child: AppErrorState(
              message: friendlyError(e, context.l10n),
              onRetry: () => ref.invalidate(sellerOrdersProvider),
            ),
          ),
          data: (page) => page.items.isEmpty
              ? const SliverToBoxAdapter(child: OrdersEmpty(side: .shop))
              : SliverPadding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  sliver: SliverList.builder(
                    itemCount: page.items.length + 2,
                    itemBuilder: (_, row) {
                      if (row == 0) return const OrderFileActions();
                      if (row > page.items.length) {
                        return AppLoadMoreFooter(
                          hasMore: page.hasMore,
                          loading: page.loadingMore,
                          failed: page.loadMoreFailed,
                          onLoadMore: () => ref.read(sellerOrdersProvider.notifier).loadMore(),
                        );
                      }
                      return SellerOrderCard(order: page.items[row - 1], moneyLocale: locale);
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

/// Shipping many orders at once and downloading them.
@visibleForTesting
class OrderFileActions extends StatelessWidget {
  const OrderFileActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.xs,
      children: [
        OutlinedButton.icon(
          key: AppWidgetKeys.shipOrdersOpen,
          onPressed: () => const ShipOrdersRoute().push<void>(context),
          icon: const Icon(Icons.local_shipping_outlined),
          label: Text(context.l10n.shipOrdersTitle),
        ),
        const DownloadOrdersButton(),
      ],
    );
  }
}

@visibleForTesting
class SellerOrderCard extends StatelessWidget {
  const SellerOrderCard({required this.order, required this.moneyLocale, super.key});

  final OrderModel order;

  /// The locale its amount is written in.
  final String moneyLocale;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.sm),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Column(
              crossAxisAlignment: .start,
              children: [
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xs,
                  crossAxisAlignment: .center,
                  children: [
                    Text(
                      '#${order.shortId}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: .w900),
                    ),
                    AppOrderStatusBadge(status: order.status),
                  ],
                ),
                AppSpace.gapXs,
                Text(order.customerName.isEmpty ? context.l10n.customer : order.customerName),
                Text(
                  context.l10n.joinedFacts(
                    context.l10n.itemCount(order.items.length),
                    order.totalBaht.asCurrency(moneyLocale),
                  ),
                ),
                if (order.shipByToShow case final day?) ShipByLine(day: day),
                if (order.cancelReason case final reason?)
                  Text(cancelReasonLabel(context.l10n, reason)),
              ],
            ),
            SellerOrderRecipient(
              recipient: order.shippingRecipient,
              phone: order.shippingPhone,
              address: order.deliveryAddress,
            ),
            if (order.customerNote.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.xs),
                child: Row(
                  crossAxisAlignment: .start,
                  spacing: AppSpace.xs,
                  children: [
                    const Icon(Icons.edit_note_rounded, size: 20),
                    Expanded(child: Text(order.customerNote)),
                  ],
                ),
              ),
            const SizedBox(height: AppSpace.sm),
            Wrap(
              alignment: .end,
              crossAxisAlignment: .center,
              spacing: AppSpace.sm,
              children: [
                ShopCancelButton(orderId: order.id, status: order.status),
                PackingSlipButton(orderId: order.id, status: order.status),
                SellerFulfillmentAction(orderId: order.id, status: order.status),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

@visibleForTesting
class SellerFulfillmentAction extends ConsumerWidget {
  const SellerFulfillmentAction({super.key, required this.orderId, required this.status});

  final String orderId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updating = ref.watch(
      sellerFulfillmentProvider.select((state) => state.updatingOrderId == orderId),
    );
    final nextStatus = switch (status) {
      'paid' => 'processing',
      'processing' => 'shipped',
      'shipped' => 'delivered',
      _ => null,
    };
    if (nextStatus == null) return const SizedBox.shrink();
    final label = switch (nextStatus) {
      'processing' => context.l10n.startProcessing,
      'shipped' => context.l10n.addTrackingShip,
      _ => context.l10n.markDelivered,
    };
    return FilledButton.tonalIcon(
      onPressed: updating
          ? null
          : () {
              if (nextStatus == 'shipped') {
                unawaited(_showShippingDialog(context, ref));
              } else {
                unawaited(ref.read(sellerFulfillmentProvider.notifier).update(orderId, nextStatus));
              }
            },
      icon: updating
          ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.arrow_forward_rounded),
      label: Text(label),
    );
  }

  Future<void> _showShippingDialog(BuildContext context, WidgetRef ref) async {
    final carrier = TextEditingController();
    final tracking = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      routeSettings: const RouteSettings(name: 'seller-shipping-details'),
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(dialogContext.l10n.shippingDetails),
        content: Column(
          mainAxisSize: .min,
          children: [
            ParcelCarrierField(controller: carrier),
            AppSpace.gapSm,
            TextField(
              controller: tracking,
              decoration: InputDecoration(labelText: dialogContext.l10n.trackingNumber),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final carrierValue = carrier.text.trim();
              final trackingValue = tracking.text.trim();
              if (carrierValue.isEmpty || trackingValue.isEmpty) return;
              Navigator.pop(dialogContext, (carrierValue, trackingValue));
            },
            child: Text(dialogContext.l10n.shipOrder),
          ),
        ],
      ),
    );
    carrier.dispose();
    tracking.dispose();
    if (!context.mounted || result == null) return;
    final (trackingCarrier, trackingNumber) = result;
    unawaited(
      ref
          .read(sellerFulfillmentProvider.notifier)
          .update(
            orderId,
            'shipped',
            trackingCarrier: trackingCarrier,
            trackingNumber: trackingNumber,
          ),
    );
  }
}
