import 'dart:async';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/widgets/saved_items_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final selectedLineIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final value = cart.value;
    final selectedIds = value == null
        ? selectedLineIds
        : selectedLineIds.intersection(value.items.map((item) => item.lineId).toSet());
    final selectedTotal = value?.selectedTotal(selectedIds) ?? 0;
    final selectedCount = value?.selectedCount(selectedIds) ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.myCart)),
      bottomNavigationBar: value == null
          ? null
          : CartFooter(
              allSelected: value.items.isNotEmpty && selectedCount == value.items.length,
              selectedCount: selectedCount,
              selectedTotal: selectedTotal,
              onSelectAll: (checked) {
                setState(() {
                  selectedLineIds
                    ..clear()
                    ..addAll(checked ? value.items.map((item) => item.lineId) : const <String>[]);
                });
              },
              onCheckout: selectedCount == 0 || ref.watch(offlineProvider)
                  ? null
                  : () {
                      unawaited(
                        CheckoutRoute(cartLineIds: selectedIds.join(',')).push<void>(context),
                      );
                    },
            ),
      body: ResponsiveCenter(
        child: cart.when(
          loading: () => const AppSkeletonList(rows: 4),
          error: (e, _) => AppErrorState(
            message: friendlyError(e, context.l10n),
            onRetry: () => ref.invalidate(cartProvider),
          ),
          data: (value) {
            if (value.items.isEmpty && value.savedItems.isEmpty) {
              return AppEmptyState(
                icon: Icons.shopping_cart_outlined,
                title: context.l10n.yourCartIsEmpty,
                message: context.l10n.addProductsFromTheHomeScreen,
              );
            }
            final groups = value.groupByShop();
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
              itemCount: groups.length + (value.savedItems.isEmpty ? 0 : 1),
              itemBuilder: (_, i) {
                if (i == groups.length) {
                  return Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      if (groups.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(context.l10n.yourCartIsEmpty, textAlign: .center),
                        ),
                      SavedItemsSection(
                        items: value.savedItems,
                        onMoveToCart: _moveToCart,
                        onRemove: _removeSaved,
                      ),
                    ],
                  );
                }
                final group = groups[i];
                return CartShopSection(
                  sellerId: group.sellerId,
                  sellerName: group.sellerName,
                  shopSelected:
                      group.items.isNotEmpty &&
                      group.items.every((item) => selectedIds.contains(item.lineId)),
                  onShopSelected: (checked) => setState(() {
                    if (checked) {
                      selectedLineIds.addAll(group.lineIdSet());
                    } else {
                      selectedLineIds.removeAll(group.lineIdSet());
                    }
                  }),
                  lines: [
                    for (final item in group.items)
                      Dismissible(
                        key: AppWidgetKeys.cartLine('${item.productId}:${item.variantId}'),
                        onDismissed: (_) => _removeItem(item),
                        child: CartItemCard(
                          lineId: item.lineId,
                          name: item.name,
                          image: item.image,
                          price: item.price,
                          regularPrice: item.regularPrice,
                          quantityDiscountPercent: item.quantityDiscountPercent,
                          quantity: item.quantity,
                          variantName: item.variantName,
                          variantSku: item.variantSku,
                          selected: selectedIds.contains(item.lineId),
                          onSelected: (checked) => setState(() {
                            if (checked) {
                              selectedLineIds.add(item.lineId);
                            } else {
                              selectedLineIds.remove(item.lineId);
                            }
                          }),
                          onDecrease: item.quantity > 1
                              ? () => _updateQuantity(item, item.quantity - 1)
                              : null,
                          onIncrease: () => _updateQuantity(item, item.quantity + 1),
                          onSaveForLater: () => _saveForLater(item),
                          onRemove: () => _removeItem(item),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _updateQuantity(CartItemModel item, int quantity) async {
    final context = this.context;
    try {
      await ref
          .read(cartProvider.notifier)
          .updateQuantity(
            item.productId,
            quantity,
            variantId: item.variantId.isEmpty ? null : item.variantId,
          );
    } on DioException catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  Future<void> _removeItem(CartItemModel item) async {
    final context = this.context;
    selectedLineIds.remove(item.lineId);
    try {
      await ref
          .read(cartProvider.notifier)
          .remove(item.productId, variantId: item.variantId.isEmpty ? null : item.variantId);
    } on DioException catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  Future<void> _saveForLater(CartItemModel item) async {
    final context = this.context;
    selectedLineIds.remove(item.lineId);
    try {
      await ref.read(cartProvider.notifier).saveForLater(item);
    } on DioException catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  Future<void> _moveToCart(SavedCartItem saved) async {
    final context = this.context;
    final requested = saved.line.quantity;
    try {
      final added = await ref.read(cartProvider.notifier).moveToCart(saved);
      if (!context.mounted) return;
      if (added < requested) {
        ref
            .read(appMessengerProvider)
            .show(context, context.l10n.buyAgainFewerLeft(added, requested));
      }
    } on DioException catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  Future<void> _removeSaved(SavedCartItem saved) async {
    final context = this.context;
    try {
      await ref.read(cartProvider.notifier).removeSaved(saved);
    } on DioException catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  void _showActionError(BuildContext context, Object error) {
    if (!context.mounted) return;
    ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
  }
}

@visibleForTesting
class CartShopSection extends StatelessWidget {
  const CartShopSection({
    super.key,
    required this.sellerId,
    required this.sellerName,
    required this.shopSelected,
    required this.onShopSelected,
    required this.lines,
  });

  final String sellerId;
  final String sellerName;

  /// Whether every line of this shop is selected for checkout.
  final bool shopSelected;
  final ValueChanged<bool> onShopSelected;

  /// The shop's cart lines, one [CartItemCard] each.
  final List<Widget> lines;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 12, 6),
            child: Row(
              children: [
                Checkbox(
                  value: shopSelected,
                  semanticLabel: context.l10n.cartSelectShop(sellerName),
                  onChanged: (value) => onShopSelected(value ?? false),
                  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(.circular(5))),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: const BorderRadius.all(.circular(3)),
                  ),
                  child: Text(
                    context.l10n.mallBadge,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 12,
                      fontWeight: .w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextButton(
                    onPressed: sellerId.isEmpty
                        ? null
                        : () => SellerProfileRoute(seller: sellerId).push<void>(context),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        sellerName,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: .w900),
                      ),
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const Divider(height: 1),
          ...lines,
        ],
      ),
    );
  }
}

@visibleForTesting
class CartItemCard extends ConsumerWidget {
  const CartItemCard({
    super.key,
    required this.lineId,
    required this.name,
    required this.image,
    required this.price,
    required this.quantity,
    required this.variantName,
    required this.variantSku,
    required this.selected,
    required this.onSelected,
    required this.onDecrease,
    required this.onIncrease,
    required this.onSaveForLater,
    required this.onRemove,
    this.regularPrice,
    this.quantityDiscountPercent = 0,
  });

  final String lineId;
  final String name;
  final String image;
  final double price;

  /// The price before a flash sale, struck through beside the sale price.
  final double? regularPrice;
  final int quantityDiscountPercent;
  final int quantity;
  final String variantName;
  final String variantSku;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback? onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onSaveForLater;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final moneyLocale = ref.watch(moneyLocaleProvider);
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 12, 10, 12),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Checkbox(
            key: AppWidgetKeys.cartLineCheckbox(lineId),
            value: selected,
            semanticLabel: l10n.cartSelectItem(name),
            onChanged: (value) => onSelected(value ?? false),
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(.circular(5))),
          ),
          ClipRRect(
            borderRadius: const BorderRadius.all(.circular(10)),
            child: AppProductImage(image: image, width: 84, height: 84),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: const TextStyle(fontWeight: .w800),
                ),
                if (variantName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [variantName, if (variantSku.isNotEmpty) variantSku].join(' • '),
                    style: TextStyle(color: colors.onSurfaceVariant, fontWeight: .w700),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: .center,
                  children: [
                    Text(
                      price.asCurrency(moneyLocale),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: .w900,
                        fontSize: 17,
                      ),
                    ),
                    if (regularPrice case final regular?) ...[
                      Semantics(
                        label: l10n.flashSaleRegularPrice(regular.asCurrency(moneyLocale)),
                        excludeSemantics: true,
                        child: Text(
                          regular.asCurrency(moneyLocale),
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            decoration: .lineThrough,
                          ),
                        ),
                      ),
                      Text(
                        quantityDiscountPercent > 0
                            ? l10n.quantityDiscountApplied(quantityDiscountPercent)
                            : l10n.flashSaleTitle,
                        style: TextStyle(color: colors.primary, fontWeight: .w800),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  crossAxisAlignment: .center,
                  children: [
                    Row(
                      mainAxisSize: .min,
                      children: [
                        CartQuantityButton(
                          tooltip: l10n.decreaseQuantity,
                          icon: Icons.remove_rounded,
                          onPressed: onDecrease,
                        ),
                        Container(
                          width: 38,
                          height: 32,
                          alignment: Alignment.center,
                          color: colors.surfaceContainerHighest,
                          child: Text('$quantity', style: const TextStyle(fontWeight: .w800)),
                        ),
                        CartQuantityButton(
                          tooltip: l10n.increaseQuantity,
                          icon: Icons.add_rounded,
                          onPressed: onIncrease,
                        ),
                      ],
                    ),
                    IconButton(
                      key: AppWidgetKeys.saveForLater(lineId),
                      tooltip: l10n.saveForLater,
                      icon: const Icon(Icons.bookmark_add_outlined),
                      onPressed: onSaveForLater,
                    ),
                    IconButton(
                      tooltip: context.l10n.remove,
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: onRemove,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CartQuantityButton extends StatelessWidget {
  const CartQuantityButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 48,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: 18,
        icon: Icon(icon),
        onPressed: onPressed,
      ),
    );
  }
}

@visibleForTesting
class CartFooter extends ConsumerWidget {
  const CartFooter({
    super.key,
    required this.allSelected,
    required this.selectedCount,
    required this.selectedTotal,
    required this.onSelectAll,
    required this.onCheckout,
  });

  final bool allSelected;
  final int selectedCount;
  final double selectedTotal;
  final ValueChanged<bool> onSelectAll;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moneyLocale = ref.watch(moneyLocaleProvider);
    return AppActionBar(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Checkbox(
                value: allSelected,
                semanticLabel: context.l10n.cartSelectAll,
                onChanged: (value) => onSelectAll(value ?? false),
              ),
              Expanded(
                child: Text(context.l10n.all, style: const TextStyle(fontWeight: .w800)),
              ),
              Flexible(
                child: Text(
                  context.l10n.total,
                  textAlign: .end,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppGradientText(
              selectedTotal.asCurrency(moneyLocale),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: AppWidgetKeys.cartCheckoutButton,
            onPressed: onCheckout,
            child: Text(context.l10n.checkoutCount(selectedCount), textAlign: .center),
          ),
        ],
      ),
    );
  }
}
