import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/cancel_order_dialog.dart';
import 'package:ecommerce_frontend/features/returns/presentation/widgets/return_widgets.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

@visibleForTesting
class SellerAnalyticsTab extends ConsumerWidget {
  const SellerAnalyticsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final l10n = context.l10n;
    final analytics = ref.watch(sellerAnalyticsProvider);
    return analytics.when(
      loading: () => const AppSkeletonList(rows: 4),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(sellerAnalyticsProvider),
      ),
      data: (value) => RefreshIndicator(
        onRefresh: () => ref.refresh(sellerAnalyticsProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SellerAnalyticsMetric(
                  label: l10n.revenue30Days,
                  value: (value.revenueSatang / 100).asCurrency(locale),
                  icon: Icons.payments_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.paidOrders,
                  value: '${value.paidOrders}',
                  icon: Icons.receipt_long_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.unitsSold,
                  value: '${value.unitsSold}',
                  icon: Icons.inventory_2_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.averageOrder,
                  value: (value.averageOrderSatang / 100).asCurrency(locale),
                  icon: Icons.analytics_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.lowStock,
                  value: '${value.lowStockProducts}',
                  icon: Icons.warning_amber_rounded,
                ),
                SellerAnalyticsMetric(
                  label: l10n.unitsReturned,
                  value: '${value.unitsReturned}',
                  icon: Icons.assignment_return_outlined,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              l10n.topProducts,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 8),
            if (value.topProducts.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.insights_outlined),
                  title: Text(context.l10n.noPaidSalesInPeriod),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final product in value.topProducts)
                      ListTile(
                        title: Text(product.name, maxLines: 1, overflow: .ellipsis),
                        subtitle: Text(l10n.unitsSoldCount(product.unitsSold)),
                        trailing: Text((product.salesSatang / 100).asCurrency(locale)),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Text(
              l10n.returnsByProduct,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final product in value.returnProducts)
                    ListTile(
                      key: AppWidgetKeys.sellerReturnProduct(product.productId),
                      title: Text(product.name, maxLines: 2, overflow: .ellipsis),
                      subtitle: Text(
                        [
                          if (product.unitsSold > 0)
                            l10n.returnedOfSold(
                              product.unitsReturned,
                              product.unitsSold,
                              (product.returnRateBps / 10000).asPercent(locale),
                            )
                          else
                            l10n.returnedUnits(product.unitsReturned),
                          for (final reason in product.reasons)
                            l10n.returnReasonUnits(
                              returnReasonLabel(l10n, .fromApi(reason.reason)),
                              reason.units,
                            ),
                        ].join('\n'),
                      ),
                    ),
                  if (value.returnProducts.isEmpty) ListTile(title: Text(l10n.noReturnsInPeriod)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.cancelReasonsTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final row in value.cancelReasons)
                    ListTile(
                      dense: true,
                      title: Text(cancelReasonLabel(l10n, row.reason)),
                      trailing: Text(l10n.orderCount(row.orders)),
                    ),
                  if (value.cancelReasons.isEmpty)
                    ListTile(title: Text(l10n.noCancelledOrdersInPeriod)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.dailyPerformance,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final day in value.daily.reversed.take(14))
                    ListTile(
                      dense: true,
                      title: Text(day.date),
                      subtitle: Text(l10n.orderCount(day.orders)),
                      trailing: Text((day.revenueSatang / 100).asCurrency(locale)),
                    ),
                  if (value.daily.isEmpty) ListTile(title: Text(context.l10n.noDailySalesYet)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@visibleForTesting
class SellerAnalyticsMetric extends StatelessWidget {
  const SellerAnalyticsMetric({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                value,
                maxLines: 1,
                overflow: .ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
              ),
              const SizedBox(height: 4),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
