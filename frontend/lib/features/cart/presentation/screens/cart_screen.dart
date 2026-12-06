import 'dart:async';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.myCart),
      ),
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
                    ..addAll(
                      checked ? value.items.map((item) => item.lineId) : const <String>[],
                    );
                });
              },
              onCheckout: selectedCount == 0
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
            message: friendlyError(e),
            onRetry: () => ref.invalidate(cartProvider),
          ),
          data: (value) {
            if (value.items.isEmpty) {
              return AppEmptyState(
                icon: Icons.shopping_cart_outlined,
                title: context.l10n.yourCartIsEmpty,
                message: context.l10n.addProductsFromTheHomeScreen,
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
              itemCount: value.shopGroups.length,
              itemBuilder: (_, i) {
                final group = value.shopGroups[i];
                return CartShopSection(
                  sellerId: group.sellerId,
                  sellerName: group.sellerName,
                  shopSelected: group.items.isNotEmpty &&
                      group.items.every((item) => selectedIds.contains(item.lineId)),
                  onShopSelected: (checked) => setState(() {
                    if (checked) {
                      selectedLineIds.addAll(group.lineIds);
                    } else {
                      selectedLineIds.removeAll(group.lineIds);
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
      await ref.read(cartProvider.notifier).updateQuantity(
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
      await ref.read(cartProvider.notifier).remove(
            item.productId,
            variantId: item.variantId.isEmpty ? null : item.variantId,
          );
    } on DioException catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  void _showActionError(BuildContext context, Object error) {
    if (!context.mounted) return;
    ref.read(appMessengerProvider).show(context, friendlyError(error));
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
                  onChanged: (value) => onShopSelected(value ?? false),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    'Mall',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextButton(
                    onPressed: sellerId.isEmpty
                        ? null
                        : () => SellerProfileRoute(
                              seller: sellerId,
                            ).push<void>(context),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        sellerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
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
    required this.onRemove,
    this.regularPrice,
  });

  final String lineId;
  final String name;
  final String image;
  final double price;

  /// The price before a flash sale, struck through beside the sale price.
  final double? regularPrice;
  final int quantity;
  final String variantName;
  final String variantSku;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback? onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 12, 10, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            key: AppWidgetKeys.cartLineCheckbox(lineId),
            value: selected,
            onChanged: (value) => onSelected(value ?? false),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AppProductImage(image: image, width: 84, height: 84),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (variantName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      variantName,
                      if (variantSku.isNotEmpty) variantSku,
                    ].join(' • '),
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      money.format(price),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    if (regularPrice case final regular?) ...[
                      Semantics(
                        label: l10n.flashSaleRegularPrice(money.format(regular)),
                        excludeSemantics: true,
                        child: Text(
                          money.format(regular),
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                      Text(
                        l10n.flashSaleTitle,
                        style: TextStyle(color: colors.primary, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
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
                          child: Text(
                            '$quantity',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        CartQuantityButton(
                          tooltip: l10n.increaseQuantity,
                          icon: Icons.add_rounded,
                          onPressed: onIncrease,
                        ),
                      ],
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
    return SizedBox(
      width: 48,
      height: 48,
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
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    return AppActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Checkbox(
                value: allSelected,
                onChanged: (value) => onSelectAll(value ?? false),
              ),
              Expanded(
                child: Text(
                  context.l10n.all,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Flexible(
                child: Text(
                  context.l10n.total,
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppGradientText(
              money.format(selectedTotal),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: AppWidgetKeys.cartCheckoutButton,
            onPressed: onCheckout,
            child: Text(
              '${context.l10n.checkout} ($selectedCount)',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
