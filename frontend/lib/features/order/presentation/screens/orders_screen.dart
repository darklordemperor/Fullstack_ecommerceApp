import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/order_filter_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(customerOrdersProvider);
    final moneyLocale = ref.watch(moneyLocaleProvider);
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(context.l10n.myOrders)),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(customerOrdersProvider.future),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: OrderFilterBar()),
            orders.when(
              loading: () => const SliverFillRemaining(child: AppSkeletonList()),
              error: (error, _) => SliverToBoxAdapter(
                child: AppErrorState(
                  message: friendlyError(error, context.l10n),
                  onRetry: () => ref.invalidate(customerOrdersProvider),
                ),
              ),
              data: (page) => page.items.isEmpty
                  ? const SliverToBoxAdapter(child: CustomerOrdersEmpty())
                  : SliverPadding(
                      padding: const EdgeInsets.all(AppSpace.md),
                      sliver: SliverList.separated(
                        itemCount: page.items.length + 1,
                        separatorBuilder: (_, _) => AppSpace.gapSm,
                        itemBuilder: (_, index) => index == page.items.length
                            ? AppLoadMoreFooter(
                                hasMore: page.hasMore,
                                loading: page.loadingMore,
                                failed: page.loadMoreFailed,
                                onLoadMore: () =>
                                    ref.read(customerOrdersProvider.notifier).loadMore(),
                              )
                            : CustomerOrderCard(order: page.items[index], moneyLocale: moneyLocale),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// No orders at all, or none that match the search and status.
class CustomerOrdersEmpty extends ConsumerWidget {
  const CustomerOrdersEmpty({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final everything = ref.watch(customerOrderFilterProvider.select((filter) => filter.isEmpty));
    return Column(
      children: [
        AppEmptyState(
          icon: everything ? Icons.receipt_long_outlined : Icons.search_off_rounded,
          title: everything ? l10n.noOrdersYet : l10n.ordersNoMatch,
          message: everything ? l10n.placedOrdersWillAppearHerePull : l10n.ordersNoMatchMessage,
        ),
        if (!everything)
          TextButton(
            onPressed: () => ref.read(customerOrderFilterProvider.notifier).clear(),
            child: Text(l10n.ordersShowAll),
          ),
      ],
    );
  }
}

/// One order in the list; opens its page.
class CustomerOrderCard extends StatelessWidget {
  const CustomerOrderCard({required this.order, required this.moneyLocale, super.key});

  final OrderModel order;

  /// The locale its amount is written in.
  final String moneyLocale;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: .circular(16),
        onTap: () => OrderDetailRoute(id: order.id).push<void>(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                crossAxisAlignment: .center,
                children: [
                  Text('#${order.shortId}', style: const TextStyle(fontWeight: .w900)),
                  AppOrderStatusBadge(status: order.status),
                ],
              ),
              Text(context.l10n.itemCount(order.items.length)),
              if (order.sellerName.isNotEmpty)
                TextButton.icon(
                  onPressed: order.sellerId.isEmpty
                      ? null
                      : () => SellerProfileRoute(seller: order.sellerId).push<void>(context),
                  icon: const Icon(Icons.storefront_outlined),
                  label: Text(order.sellerName),
                ),
              AppSpace.gapXs,
              AppGradientText(
                order.totalBaht.asCurrency(moneyLocale),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
              ),
              if (order.trackingNumber?.isNotEmpty == true) ...[
                AppSpace.gapSm,
                Text(
                  [
                    order.trackingCarrier ?? '',
                    order.trackingNumber ?? '',
                  ].where((part) => part.isNotEmpty).join(': '),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
