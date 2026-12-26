import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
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
          itemCount: items.length + 1,
          separatorBuilder: (_, _) => AppSpace.gapSm,
          itemBuilder: (_, i) => i == items.length
              ? footer
              : Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(10),
                    leading: ClipRRect(
                      borderRadius: const BorderRadius.all(.circular(8)),
                      child: AppProductImage(image: items[i].mainImage, width: 60, height: 60),
                    ),
                    title: Text(items[i].name, maxLines: 1, overflow: .ellipsis),
                    subtitle: Column(
                      crossAxisAlignment: .start,
                      mainAxisSize: .min,
                      children: [
                        Text(
                          context.l10n.joinedFacts(
                            items[i].price.asCurrency(locale),
                            context.l10n.stockCount(items[i].stock),
                          ),
                        ),
                        if (items[i].hidden) ProductHiddenLabel(publishAt: items[i].publishAt),
                        SellerRestockWaitingLabel(productId: items[i].id),
                        StockAlertButton(productId: items[i].id, productName: items[i].name),
                        QuantityDiscountButton(product: items[i]),
                        HideProductButton(
                          productId: items[i].id,
                          productName: items[i].name,
                          hidden: items[i].hidden,
                          publishAt: items[i].publishAt,
                        ),
                      ],
                    ),
                    trailing: Wrap(
                      children: [
                        IconButton(
                          tooltip: context.l10n.editProduct,
                          icon: const Icon(Icons.edit),
                          onPressed: () =>
                              SellerProductFormRoute(id: items[i].id).push<void>(context),
                        ),
                        IconButton(
                          tooltip: context.l10n.delete,
                          color: Theme.of(context).colorScheme.error,
                          icon: productMutation.isDeleting(items[i].id)
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.delete_outline),
                          onPressed: productMutation.operation == null
                              ? () => _confirmDelete(context, ref, items[i].id)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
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
