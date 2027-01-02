import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/stock_forecast_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What a shop should order again first (`/seller/stock-forecast`).
class StockForecastScreen extends ConsumerWidget {
  const StockForecastScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.stockForecastTitle)),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(sellerStockForecastProvider.future),
        child: ref
            .watch(sellerStockForecastProvider)
            .when(
              loading: () => const AppSkeletonList(),
              error: (error, _) => AppErrorState(
                message: friendlyError(error, l10n),
                onRetry: () => ref.invalidate(sellerStockForecastProvider),
              ),
              data: (page) => AppSectionedList(
                padding: const EdgeInsets.all(AppSpace.md),
                physics: const AlwaysScrollableScrollPhysics(),
                leading: [
                  if (page.items.isEmpty)
                    AppEmptyState(
                      icon: Icons.hourglass_empty_rounded,
                      title: l10n.stockForecastEmpty,
                      message: l10n.stockForecastEmptyMessage,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.sm),
                      child: Text(l10n.stockForecastHelp),
                    ),
                ],
                itemCount: page.items.length,
                itemBuilder: (_, index) => StockForecastCard(forecast: page.items[index]),
                trailing: [
                  AppLoadMoreFooter(
                    hasMore: page.hasMore,
                    loading: page.loadingMore,
                    failed: page.loadMoreFailed,
                    onLoadMore: () => ref.read(sellerStockForecastProvider.notifier).loadMore(),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}

/// One product or variant; opens the product to change its stock.
@visibleForTesting
class StockForecastCard extends StatelessWidget {
  const StockForecastCard({required this.forecast, super.key});

  final StockForecastModel forecast;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: () => SellerProductFormRoute(id: forecast.productId).push<void>(context),
        title: Text(
          forecast.variantName.isEmpty
              ? forecast.productName
              : l10n.joinedFacts(forecast.productName, forecast.variantName),
          maxLines: 2,
          overflow: .ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              forecast.stock <= 0
                  ? l10n.flashSaleStatusSoldOut
                  : l10n.stockForecastDays(forecast.daysLeft),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: .w800,
                color: forecast.isUrgent ? theme.colorScheme.error : null,
              ),
            ),
            Text(l10n.stockForecastPace(forecast.stock, forecast.unitsSold, forecast.soldInDays)),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
