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
        title: Text(tr(ref, 'My Orders', 'คำสั่งซื้อของฉัน')),
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppErrorState(
          message: friendlyError(error),
          onRetry: () => ref.invalidate(customerOrdersProvider),
        ),
        data: (items) {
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
                        title: tr(ref, 'No orders yet', 'ยังไม่มีคำสั่งซื้อ'),
                        message: tr(
                          ref,
                          'Placed orders will appear here. Pull down to refresh.',
                          'คำสั่งซื้อจะแสดงที่นี่ ลากลงเพื่อรีเฟรช',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpace.md),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => AppSpace.gapSm,
                    itemBuilder: (context, index) {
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
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '#${order.shortId}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    Chip(
                                      label: Text(
                                        orderStatusLabel(ref, order.status),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${order.items.length} ${tr(ref, 'items', 'รายการ')}',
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
                                Text(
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
