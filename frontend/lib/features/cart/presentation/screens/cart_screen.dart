import 'dart:async';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
        title: Text(tr(ref, 'My Cart', 'ตะกร้าของฉัน')),
      ),
      bottomNavigationBar: value == null
          ? null
          : _CartFooter(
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
                      final uri = Uri(
                        path: '/checkout',
                        queryParameters: {
                          'cartLineIds': selectedIds.join(','),
                        },
                      );
                      unawaited(context.push(uri.toString()));
                    },
            ),
      body: ResponsiveCenter(
        child: cart.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => AppErrorState(
            message: friendlyError(e),
            onRetry: () => ref.invalidate(cartProvider),
          ),
          data: (value) {
            if (value.items.isEmpty) {
              return AppEmptyState(
                icon: Icons.shopping_cart_outlined,
                title: tr(ref, 'Your cart is empty', 'ตะกร้าของคุณว่าง'),
                message: tr(
                  ref,
                  'Add products from the home screen when you are ready.',
                  'เลือกสินค้าเพิ่มจากหน้าแรกเมื่อพร้อม',
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
              itemCount: value.shopGroups.length,
              itemBuilder: (_, i) {
                final group = value.shopGroups[i];
                return _CartShopSection(
                  group: group,
                  selectedLineIds: selectedIds,
                  onShopSelected: (checked) => setState(() {
                    if (checked) {
                      selectedLineIds.addAll(group.lineIds);
                    } else {
                      selectedLineIds.removeAll(group.lineIds);
                    }
                  }),
                  onItemSelected: (item, {required checked}) => setState(() {
                    if (checked) {
                      selectedLineIds.add(item.lineId);
                    } else {
                      selectedLineIds.remove(item.lineId);
                    }
                  }),
                  onDecrease: (item) => _updateQuantity(item, item.quantity - 1),
                  onIncrease: (item) => _updateQuantity(item, item.quantity + 1),
                  onRemove: (item) => _removeItem(item),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _updateQuantity(CartItemModel item, int quantity) async {
    try {
      await ref.read(cartProvider.notifier).updateQuantity(
            item.productId,
            quantity,
            variantId: item.variantId.isEmpty ? null : item.variantId,
          );
    } on DioException catch (error) {
      _showActionError(error);
    }
  }

  Future<void> _removeItem(CartItemModel item) async {
    selectedLineIds.remove(item.lineId);
    try {
      await ref.read(cartProvider.notifier).remove(
            item.productId,
            variantId: item.variantId.isEmpty ? null : item.variantId,
          );
    } on DioException catch (error) {
      _showActionError(error);
    }
  }

  void _showActionError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(error))));
  }
}

class _CartShopSection extends ConsumerWidget {
  const _CartShopSection({
    required this.group,
    required this.selectedLineIds,
    required this.onShopSelected,
    required this.onItemSelected,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final CartShopGroup group;
  final Set<String> selectedLineIds;
  final ValueChanged<bool> onShopSelected;
  final void Function(CartItemModel item, {required bool checked}) onItemSelected;
  final ValueChanged<CartItemModel> onDecrease;
  final ValueChanged<CartItemModel> onIncrease;
  final ValueChanged<CartItemModel> onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedInShop = group.items.where((item) => selectedLineIds.contains(item.lineId));
    final shopSelected = group.items.isNotEmpty && selectedInShop.length == group.items.length;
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
                    onPressed: group.sellerId.isEmpty
                        ? null
                        : () => SellerProfileRoute(
                              seller: group.sellerId,
                            ).push<void>(context),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        group.sellerName,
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
          for (final item in group.items)
            Dismissible(
              key: ValueKey('${item.productId}:${item.variantId}'),
              onDismissed: (_) => onRemove(item),
              child: _CartItemCard(
                item: item,
                selected: selectedLineIds.contains(item.lineId),
                onSelected: (checked) => onItemSelected(item, checked: checked),
                onDecrease: item.quantity > 1 ? () => onDecrease(item) : null,
                onIncrease: () => onIncrease(item),
                onRemove: () => onRemove(item),
              ),
            ),
        ],
      ),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  const _CartItemCard({
    required this.item,
    required this.selected,
    required this.onSelected,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final CartItemModel item;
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
            key: AppWidgetKeys.cartLineCheckbox(item.lineId),
            value: selected,
            onChanged: (value) => onSelected(value ?? false),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AppProductImage(image: item.image, width: 84, height: 84),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (item.variantName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      item.variantName,
                      if (item.variantSku.isNotEmpty) item.variantSku,
                    ].join(' • '),
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  money.format(item.price),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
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
                            '${item.quantity}',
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
                      tooltip: tr(ref, 'Remove', 'ลบ'),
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

class _CartFooter extends ConsumerWidget {
  const _CartFooter({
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
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
        ),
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
                    tr(ref, 'All', 'ทั้งหมด'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Flexible(
                  child: Text(
                    tr(ref, 'Total', 'รวมทั้งหมด'),
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            Text(
              money.format(selectedTotal),
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: AppWidgetKeys.cartCheckoutButton,
              onPressed: onCheckout,
              child: Text(
                '${tr(ref, 'Checkout', 'ชำระเงิน')} ($selectedCount)',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
