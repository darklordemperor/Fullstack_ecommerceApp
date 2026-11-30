import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/checkout_address_section.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_flow_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/coupon_stack_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({
    super.key,
    this.productId,
    this.variantId,
    this.quantity,
    this.selectedLineIds = const [],
  });

  final String? productId;
  final String? variantId;
  final int? quantity;
  final List<String> selectedLineIds;

  bool get isBuyNow => productId != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(checkoutFlowProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        if (next.orderIds.isNotEmpty) {
          ref.invalidate(customerOrdersProvider);
          for (final orderId in next.orderIds) {
            ref.invalidate(customerOrderProvider(orderId));
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              next.orderIds.isEmpty
                  ? friendlyError(
                      next.error ?? StateError('Checkout failed'),
                    )
                  : tr(
                      ref,
                      'Payment did not finish, but your order was created. Open it to retry or check its status.',
                      'การชำระเงินยังไม่เสร็จ แต่ระบบสร้างคำสั่งซื้อแล้ว เปิดคำสั่งซื้อเพื่อลองใหม่หรือตรวจสอบสถานะ',
                    ),
            ),
            action: next.orderIds.isEmpty
                ? null
                : SnackBarAction(
                    label: tr(ref, 'View order', 'ดูคำสั่งซื้อ'),
                    onPressed: () {
                      if (next.orderIds.length == 1) {
                        OrderDetailRoute(id: next.orderIds.single).go(context);
                        return;
                      }
                      const OrdersRoute().go(context);
                    },
                  ),
          ),
        );
      }
      if (next.successSerial != (previous?.successSerial ?? 0)) {
        ref.invalidate(customerOrdersProvider);
        for (final orderId in next.orderIds) {
          ref.invalidate(customerOrderProvider(orderId));
        }
        ref.read(couponStackProvider.notifier).clear();
        refreshSeller(ref);
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              tr(
                ref,
                'Payment submitted. Order status updates after confirmation.',
                'ส่งการชำระเงินแล้ว สถานะคำสั่งซื้อจะอัปเดตหลังการยืนยัน',
              ),
            ),
          ),
        );
        if (next.orderIds.length == 1) {
          OrderDetailRoute(id: next.orderIds.single).go(context);
        } else {
          const OrdersRoute().go(context);
        }
      }
    });

    final checkoutFlow = ref.watch(checkoutFlowProvider);
    final directProduct = productId == null ? null : ref.watch(productDetailProvider(productId!));
    final cart = ref.watch(cartProvider);
    final selectedIds = selectedLineIds.toSet();
    final selectedCartItems = cart.value == null
        ? const <CartItemModel>[]
        : selectedIds.isEmpty
            ? cart.value!.items
            : cart.value!.selectedItems(selectedIds);
    final directVariant = _variantById(directProduct?.value, variantId);
    final directIsValid = directProduct?.value == null ||
        directProduct!.value!.variants.isEmpty ||
        directVariant != null;
    final subtotal = isBuyNow
        ? (directVariant?.price ?? directProduct?.value?.price ?? 0) * (quantity ?? 1)
        : selectedCartItems.fold<double>(
            0,
            (sum, item) => sum + item.subtotal,
          );
    final subtotalSatang = (subtotal * 100).round();
    final couponLines = isBuyNow
        ? directProduct?.value == null
            ? const <CouponQuoteLineModel>[]
            : [
                CouponQuoteLineModel(
                  productId: productId!,
                  variantId: variantId ?? '',
                  quantity: quantity ?? 1,
                ),
              ]
        : selectedCartItems
            .map(
              (item) => CouponQuoteLineModel(
                productId: item.productId,
                variantId: item.variantId,
                quantity: item.quantity,
              ),
            )
            .toList(growable: false);
    final couponStack = ref.watch(couponStackProvider);
    final quote = couponStack.value?.subtotalSatang == subtotalSatang ? couponStack.value : null;
    final sellerDiscount = (quote?.sellerDiscountSatang ?? 0) / 100;
    final platformDiscount = (quote?.platformDiscountSatang ?? 0) / 100;
    final total = quote?.totalBaht ?? subtotal;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(tr(ref, 'Checkout', 'ชำระเงิน')),
      ),
      bottomNavigationBar: _CheckoutFooter(
        total: total,
        enabled: directIsValid,
        onPlaceOrder: () => _placeOrder(
          context,
          ref,
          subtotalSatang,
          selectedCartItems,
        ),
        isSubmitting: checkoutFlow.isSubmitting,
      ),
      body: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const CheckoutAddressSection(),
            const SizedBox(height: 10),
            if (isBuyNow)
              directProduct!.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => AppErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(productDetailProvider(productId!)),
                ),
                data: (product) {
                  final variant = _variantById(product, variantId);
                  if (product.variants.isNotEmpty && variant == null) {
                    return AppErrorState(
                      message: 'The selected product option is no longer available.',
                      onRetry: () => goBack(context),
                    );
                  }
                  return _ProductSection(
                    items: [
                      _CheckoutItem.fromProduct(
                        product,
                        quantity ?? 1,
                        variant: variant,
                      ),
                    ],
                  );
                },
              )
            else
              cart.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => AppErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(cartProvider),
                ),
                data: (_) => _ProductSection(
                  items: selectedCartItems.map(_CheckoutItem.fromCart).toList(growable: false),
                ),
              ),
            const SizedBox(height: 10),
            _Section(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(tr(ref, 'Standard Delivery', 'จัดส่งมาตรฐาน')),
                    subtitle: Text(
                      tr(ref, 'Domestic shipping', 'จัดส่งภายในประเทศ'),
                    ),
                    trailing: Text(tr(ref, 'Free', 'ฟรี')),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(tr(ref, 'Payment', 'การชำระเงิน')),
                    subtitle: Text(
                      tr(
                        ref,
                        'Secure cashless payment',
                        'ชำระเงินแบบไร้เงินสดอย่างปลอดภัย',
                      ),
                    ),
                    trailing: Icon(
                      Icons.check_circle,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _CouponSection(
              subtotalSatang: subtotalSatang,
              lines: couponLines,
            ),
            const SizedBox(height: 10),
            _Summary(
              subtotal: subtotal,
              sellerDiscount: sellerDiscount,
              platformDiscount: platformDiscount,
              total: total,
            ),
          ],
        ),
      ),
    );
  }

  void _placeOrder(
    BuildContext context,
    WidgetRef ref,
    int subtotalSatang,
    List<CartItemModel> selectedCartItems,
  ) {
    // The chosen or default book entry. While the book is still loading, or
    // for an account with only the legacy free-text address, no id is sent
    // and the API uses the default entry or that legacy address.
    final book = ref.read(addressBookProvider).value;
    final address = book == null
        ? null
        : resolveCheckoutAddress(book, ref.read(checkoutAddressSelectionProvider));
    final hasLegacyAddress = ref.read(authProvider).user?.address?.trim().isNotEmpty == true;
    if (book != null && address == null && !hasLegacyAddress) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.checkoutAddressRequired),
          action: SnackBarAction(
            label: context.l10n.addressAdd,
            onPressed: () => const AddressFormRoute().push<void>(context),
          ),
        ),
      );
      return;
    }
    final couponStack = ref.read(couponStackProvider).value;
    final quote = couponStack?.subtotalSatang == subtotalSatang ? couponStack : null;
    final selection = quote?.selection;
    if (isBuyNow) {
      unawaited(
        ref.read(checkoutFlowProvider.notifier).buyNow(
              productId!,
              quantity ?? 1,
              variantId: variantId,
              sellerCouponCode: selection?.sellerCode,
              platformCouponCode: selection?.platformCode,
              addressId: address?.id,
            ),
      );
    } else {
      unawaited(
        ref.read(checkoutFlowProvider.notifier).checkout(
              selectedLineIds.isEmpty
                  ? const <CartLineSelection>[]
                  : selectedCartItems.map((item) => item.selection).toList(growable: false),
              sellerCouponCode: selection?.sellerCode,
              platformCouponCode: selection?.platformCode,
              addressId: address?.id,
            ),
      );
    }
  }
}

ProductVariantModel? _variantById(ProductModel? product, String? id) {
  if (product == null || id == null) return null;
  for (final variant in product.variants) {
    if (variant.id == id) return variant;
  }
  return null;
}

class _CheckoutItem {
  const _CheckoutItem({
    required this.name,
    required this.image,
    required this.price,
    required this.quantity,
    required this.sellerName,
    required this.variantName,
  });

  final String name;
  final String image;
  final double price;
  final int quantity;
  final String sellerName;
  final String variantName;

  factory _CheckoutItem.fromCart(CartItemModel item) => _CheckoutItem(
        name: item.name,
        image: item.image,
        price: item.price,
        quantity: item.quantity,
        sellerName: item.sellerName,
        variantName: item.variantName,
      );

  factory _CheckoutItem.fromProduct(
    ProductModel product,
    int quantity, {
    ProductVariantModel? variant,
  }) =>
      _CheckoutItem(
        name: product.name,
        image: product.mainImage,
        price: variant?.price ?? product.price,
        quantity: quantity,
        sellerName: product.sellerName,
        variantName: variant?.name ?? '',
      );
}

class _ProductSection extends ConsumerWidget {
  const _ProductSection({required this.items});

  final List<_CheckoutItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return AppEmptyState(
        icon: Icons.shopping_bag_outlined,
        title: tr(ref, 'Nothing to checkout', 'ไม่มีสินค้าให้ชำระเงิน'),
        message: tr(
          ref,
          'Add a product before placing an order.',
          'เพิ่มสินค้าก่อนทำรายการสั่งซื้อ',
        ),
      );
    }
    return _Section(
      child: Column(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: AppProductImage(image: item.image, width: 64, height: 64),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                            Text(
                              [
                                item.sellerName.isEmpty
                                    ? tr(ref, 'Seller', 'ผู้ขาย')
                                    : item.sellerName,
                                if (item.variantName.isNotEmpty) item.variantName,
                              ].join(' • '),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F')
                        .format(item.price),
                  ),
                  Text('x${item.quantity}'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CouponSection extends ConsumerStatefulWidget {
  const _CouponSection({
    required this.subtotalSatang,
    required this.lines,
  });

  final int subtotalSatang;
  final List<CouponQuoteLineModel> lines;

  @override
  ConsumerState<_CouponSection> createState() => _CouponSectionState();
}

class _CouponSectionState extends ConsumerState<_CouponSection> {
  final sellerCode = TextEditingController();
  final platformCode = TextEditingController();

  @override
  void dispose() {
    sellerCode.dispose();
    platformCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couponStack = ref.watch(couponStackProvider);
    final active =
        couponStack.value?.subtotalSatang == widget.subtotalSatang ? couponStack.value : null;
    return _Section(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(ref, 'Shop and platform vouchers', 'โค้ดร้านค้าและแพลตฟอร์ม'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: sellerCode,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: tr(ref, 'Shop voucher', 'โค้ดร้านค้า'),
                hintText: 'SHOP10',
                prefixIcon: const Icon(Icons.storefront_outlined),
              ),
              onSubmitted: (_) => _apply(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: platformCode,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: tr(ref, 'Platform voucher', 'โค้ดแพลตฟอร์ม'),
                hintText: 'SAVE10',
                prefixIcon: const Icon(Icons.confirmation_number_outlined),
              ),
              onSubmitted: (_) => _apply(),
            ),
            if (couponStack.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  friendlyError(couponStack.error!),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed:
                    couponStack.isLoading || widget.subtotalSatang <= 0 || widget.lines.isEmpty
                        ? null
                        : _apply,
                child: couponStack.isLoading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(tr(ref, 'Apply vouchers', 'ใช้โค้ด')),
              ),
            ),
            if (active != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final application in active.applications)
                            Text(
                              '${application.code} • Save ฿${application.discountBaht.toStringAsFixed(2)}',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove vouchers',
                      onPressed: () {
                        sellerCode.clear();
                        platformCode.clear();
                        ref.read(couponStackProvider.notifier).clear();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _apply() {
    final selection = CouponSelectionModel.fromInputs(
      sellerCode: sellerCode.text,
      platformCode: platformCode.text,
    );
    if (!selection.hasCoupons) {
      ref.read(couponStackProvider.notifier).clear();
      return;
    }
    unawaited(
      ref.read(couponStackProvider.notifier).apply(selection, widget.lines),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({
    required this.subtotal,
    required this.sellerDiscount,
    required this.platformDiscount,
    required this.total,
  });

  final double subtotal;
  final double sellerDiscount;
  final double platformDiscount;
  final double total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    return _Section(
      child: Column(
        children: [
          ListTile(
            title: Text(tr(ref, 'Subtotal', 'ยอดสินค้า')),
            trailing: Text(money.format(subtotal)),
          ),
          if (sellerDiscount > 0)
            ListTile(
              title: Text(
                tr(ref, 'Shop voucher', 'โค้ดร้านค้า'),
              ),
              trailing: Text(
                '-${money.format(sellerDiscount)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          if (platformDiscount > 0)
            ListTile(
              title: Text(
                tr(ref, 'Platform voucher', 'โค้ดแพลตฟอร์ม'),
              ),
              trailing: Text(
                '-${money.format(platformDiscount)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ListTile(
            title: Text(tr(ref, 'Shipping', 'ค่าจัดส่ง')),
            trailing: Text(tr(ref, 'Free', 'ฟรี')),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text(tr(ref, 'Total', 'รวมทั้งหมด')),
            trailing: Text(
              money.format(total),
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutFooter extends ConsumerWidget {
  const _CheckoutFooter({
    required this.total,
    required this.enabled,
    required this.onPlaceOrder,
    required this.isSubmitting,
  });

  final double total;
  final bool enabled;
  final VoidCallback onPlaceOrder;
  final bool isSubmitting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(12),
        color: Theme.of(context).colorScheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${tr(ref, 'Total', 'รวมทั้งหมด')} ${NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F').format(total)}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: AppWidgetKeys.checkoutPlaceOrderButton,
              onPressed: total <= 0 || isSubmitting || !enabled ? null : onPlaceOrder,
              child: isSubmitting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      tr(ref, 'Place order & pay', 'สั่งซื้อและชำระเงิน'),
                      textAlign: TextAlign.center,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(child: child);
}
