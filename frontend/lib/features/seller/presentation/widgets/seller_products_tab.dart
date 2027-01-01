import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/copy_product_button.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/hide_product_button.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/quantity_discount_button.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/stock_alert_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The shop's products, with their stock, visibility and editing.
class SellerProductsTab extends ConsumerWidget {
  const SellerProductsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final products = ref.watch(sellerProductsProvider);
    final productMutation = ref.watch(sellerProductMutationProvider);
    return products.when(
      loading: () => const AppSkeletonList(),
      error: (e, _) => AppErrorState(
        message: friendlyError(e, context.l10n),
        onRetry: () => ref.invalidate(sellerProductsProvider),
      ),
      data: (page) {
        final items = page.items;
        final footer = AppLoadMoreFooter(
          hasMore: page.hasMore,
          loading: page.loadingMore,
          failed: page.loadMoreFailed,
          onLoadMore: () => ref.read(sellerProductsProvider.notifier).loadMore(),
        );
        if (items.isEmpty) {
          return AppEmptyState(
            icon: Icons.add_business_outlined,
            title: context.l10n.noProductsYet,
            message: context.l10n.createYourFirstProductToStart,
            action: FilledButton.icon(
              onPressed: () => const SellerProductFormRoute().push<void>(context),
              icon: const Icon(Icons.add),
              label: Text(context.l10n.createProduct),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
          itemCount: items.length + 2,
          separatorBuilder: (_, _) => AppSpace.gapSm,
          itemBuilder: (_, row) {
            if (row == 0) return const SellerProductTools();
            if (row > items.length) return footer;
            final product = items[row - 1];
            return Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(10),
                leading: ClipRRect(
                  borderRadius: const BorderRadius.all(.circular(8)),
                  child: AppProductImage(image: product.mainImage, width: 60, height: 60),
                ),
                title: Text(product.name, maxLines: 1, overflow: .ellipsis),
                subtitle: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Text(
                      context.l10n.joinedFacts(
                        product.price.asCurrency(locale),
                        context.l10n.stockCount(product.stock),
                      ),
                    ),
                    if (product.hidden) ProductHiddenLabel(publishAt: product.publishAt),
                    SellerRestockWaitingLabel(productId: product.id),
                    StockAlertButton(productId: product.id, productName: product.name),
                    QuantityDiscountButton(product: product),
                    HideProductButton(
                      productId: product.id,
                      productName: product.name,
                      hidden: product.hidden,
                      publishAt: product.publishAt,
                    ),
                    CopyProductButton(productId: product.id, productName: product.name),
                  ],
                ),
                trailing: Wrap(
                  children: [
                    IconButton(
                      tooltip: context.l10n.editProduct,
                      icon: const Icon(Icons.edit),
                      onPressed: () => SellerProductFormRoute(id: product.id).push<void>(context),
                    ),
                    IconButton(
                      tooltip: context.l10n.delete,
                      color: Theme.of(context).colorScheme.error,
                      icon: productMutation.isDeleting(product.id)
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline),
                      onPressed: productMutation.operation == null
                          ? () => _confirmDelete(context, ref, product.id)
                          : null,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'delete-seller-product'),
      builder: (_) => AlertDialog(
        title: Text(context.l10n.deleteProduct),
        content: Text(context.l10n.thisProductWillBeRemovedFrom),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      final deleted = await ref.read(sellerProductMutationProvider.notifier).delete(id);
      if (!context.mounted || deleted) return;
      final error = ref.read(sellerProductMutationProvider).error;
      ref
          .read(appMessengerProvider)
          .show(
            context,
            friendlyError(error ?? StateError('Unable to delete product'), context.l10n),
          );
    }
  }
}

/// The add-product button, shown only on the Products tab: on the other
/// tabs it covered their last rows and did not belong to their content.
class SellerAddProductButton extends StatelessWidget {
  const SellerAddProductButton({super.key});

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: tabs,
      builder: (context, _) => AnimatedScale(
        scale: tabs.index == 0 ? 1 : 0,
        duration: reduceMotion ? .zero : const Duration(milliseconds: 120),
        child: FloatingActionButton.extended(
          heroTag: 'seller-add-product',
          tooltip: context.l10n.product,
          onPressed: tabs.index == 0
              ? () => const SellerProductFormRoute().push<void>(context)
              : null,
          icon: const Icon(Icons.add),
          label: Text(context.l10n.product),
        ),
      ),
    );
  }
}

/// "N customers waiting" under a seller's product that customers asked to
/// hear about when it is back in stock. Shows nothing without demand.
@visibleForTesting
class SellerRestockWaitingLabel extends ConsumerWidget {
  const SellerRestockWaitingLabel({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final waiting = ref.watch(
      sellerRestockWaitingProvider.select((demand) => demand.value?[productId]),
    );
    if (waiting case final count? when count > 0) {
      final colors = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(Icons.notifications_active_outlined, size: 16, color: colors.primary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                l10n.restockWaitingCount(count),
                style: TextStyle(color: colors.primary, fontWeight: .w700),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Opens what a shop does with all its products: how long the stock lasts, how
/// they stand on its page, and changing several at once.
@visibleForTesting
class SellerProductTools extends StatelessWidget {
  const SellerProductTools({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.sm,
      children: [
        OutlinedButton.icon(
          key: AppWidgetKeys.stockForecastOpen,
          onPressed: () => const StockForecastRoute().push<void>(context),
          icon: const Icon(Icons.hourglass_bottom_rounded),
          label: Text(context.l10n.stockForecastTitle),
        ),
        OutlinedButton.icon(
          key: AppWidgetKeys.shopSectionsOpen,
          onPressed: () => const ShopSectionsRoute().push<void>(context),
          icon: const Icon(Icons.view_carousel_outlined),
          label: Text(context.l10n.shopSectionsTitle),
        ),
        OutlinedButton.icon(
          key: AppWidgetKeys.changeProductsOpen,
          onPressed: () => const ChangeProductsRoute().push<void>(context),
          icon: const Icon(Icons.checklist_rounded),
          label: Text(context.l10n.changeProductsTitle),
        ),
      ],
    );
  }
}
