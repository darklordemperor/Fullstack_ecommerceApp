import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(customerOrdersProvider);
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.myOrders),
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppErrorState(
          message: friendlyError(error),
          onRetry: () => ref.invalidate(customerOrdersProvider),
        ),
        data: (page) {
          final items = page.items;
          final footer = AppLoadMoreFooter(
            hasMore: page.hasMore,
            loading: page.loadingMore,
            failed: page.loadMoreFailed,
            onLoadMore: () => ref.read(customerOrdersProvider.notifier).loadMore(),
          );
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(customerOrdersProvider.future),
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * .2,
                      ),
                      AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: context.l10n.noOrdersYet,
                        message: context.l10n.placedOrdersWillAppearHerePull,
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpace.md),
                    itemCount: items.length + 1,
                    separatorBuilder: (_, __) => AppSpace.gapSm,
                    itemBuilder: (context, index) {
                      if (index == items.length) return footer;
                      final order = items[index];
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => OrderDetailRoute(id: order.id).push<void>(context),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpace.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: AppSpace.sm,
                                  runSpacing: AppSpace.sm,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '#${order.shortId}',
                                      style: const TextStyle(fontWeight: FontWeight.w900),
                                    ),
                                    switch (order.status) {
                                      'cancelled' || 'refunded' => Chip(
                                          label: Text(orderStatusLabel(context, order.status)),
                                        ),
                                      _ => AppGradientPill(
                                          label: orderStatusLabel(context, order.status),
                                          accent: order.status != 'pending_payment',
                                        ),
                                    },
                                  ],
                                ),
                                Text(
                                  '${order.items.length} ${context.l10n.items}',
                                ),
                                if (order.sellerName.isNotEmpty)
                                  TextButton.icon(
                                    onPressed: order.sellerId.isEmpty
                                        ? null
                                        : () => SellerProfileRoute(
                                              seller: order.sellerId,
                                            ).push<void>(context),
                                    icon: const Icon(Icons.storefront_outlined),
                                    label: Text(order.sellerName),
                                  ),
                                AppSpace.gapXs,
                                AppGradientText(
                                  money.format(order.totalBaht),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                                if (order.trackingNumber?.isNotEmpty == true) ...[
                                  AppSpace.gapSm,
                                  Text(
                                    '${order.trackingCarrier}: ${order.trackingNumber}',
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
