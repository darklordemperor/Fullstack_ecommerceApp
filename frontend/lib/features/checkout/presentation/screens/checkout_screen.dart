import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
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
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_flow_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/shipping_quote_provider.dart';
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
    // The screen, not only the "Deliver to" card, keeps the chosen address:
    // the lazy list unbuilds the card when the customer scrolls down to
    // place the order, and the auto-dispose choice would fall back to the
    // default address.
    ref.listen(checkoutAddressSelectionProvider, (previous, next) {});
    ref.listen(checkoutFlowProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        if (next.orderIds.isNotEmpty) {
          ref.invalidate(customerOrdersProvider);
          for (final orderId in next.orderIds) {
            ref.invalidate(customerOrderProvider(orderId));
          }
        }
        ref.read(appMessengerProvider).show(
              context,
              next.orderIds.isEmpty
                  ? friendlyError(
                      next.error ?? StateError('Checkout failed'),
                    )
                  : context.l10n.paymentDidNotFinishButYour,
              action: next.orderIds.isEmpty
                  ? null
                  : SnackBarAction(
                      label: context.l10n.viewOrder,
                      onPressed: () {
                        if (next.orderIds.length == 1) {
                          OrderDetailRoute(id: next.orderIds.single).go(context);
                          return;
                        }
                        const OrdersRoute().go(context);
                      },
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
        final messenger = ref.read(appMessengerProvider).of(context);
        messenger.clear();
        messenger.show(context.l10n.paymentSubmittedOrderStatusUpdatesAfter);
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
    final selectedCartItems = checkoutCartItems(cart.value, selectedLineIds);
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
    // Shops charge delivery per order; coupons never discount it.
    final shipping = ref.watch(
      shippingQuoteProvider(
        shippingQuoteKey(
          couponLines.map(
            (line) =>
                (productId: line.productId, variantId: line.variantId, quantity: line.quantity),
          ),
        ),
      ),
    );
    final shippingBaht = (shipping.value?.shippingSatang ?? 0) / 100;
    final total = (quote?.totalBaht ?? subtotal) + shippingBaht;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.checkout),
      ),
      bottomNavigationBar: CheckoutFooter(
        total: total,
        enabled: directIsValid && !shipping.isLoading,
        onPlaceOrder: () => _placeOrder(context, ref, subtotalSatang),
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
                  return CheckoutProductSection(
                    lines: [
                      CheckoutLineTile(
                        name: product.name,
                        image: product.mainImage,
                        price: variant?.price ?? product.price,
                        quantity: quantity ?? 1,
                        sellerName: product.sellerName,
                        variantName: variant?.name ?? '',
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
                data: (_) => CheckoutProductSection(
                  lines: [
                    for (final item in selectedCartItems)
                      CheckoutLineTile(
                        name: item.name,
                        image: item.image,
                        price: item.price,
                        quantity: item.quantity,
                        sellerName: item.sellerName,
                        variantName: item.variantName,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            CheckoutSection(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(context.l10n.standardDelivery),
                    subtitle: Text(
                      context.l10n.domesticShipping,
                    ),
                    trailing: Text(context.l10n.free),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(context.l10n.payment),
                    subtitle: Text(
                      context.l10n.secureCashlessPayment,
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
            CheckoutCouponSection(
              subtotalSatang: subtotalSatang,
              canApply: couponLines.isNotEmpty,
              onApply: (sellerCode, platformCode) {
                final selection = CouponSelectionModel.fromInputs(
                  sellerCode: sellerCode,
                  platformCode: platformCode,
                );
                final coupons = ref.read(couponStackProvider.notifier);
                if (!selection.hasCoupons) {
                  coupons.clear();
                  return;
                }
                unawaited(coupons.apply(selection, couponLines));
              },
            ),
            const SizedBox(height: 10),
            CheckoutSummary(
              subtotal: subtotal,
              sellerDiscount: sellerDiscount,
              platformDiscount: platformDiscount,
              shipping: shipping.isLoading ? null : shippingBaht,
              total: total,
            ),
          ],
        ),
      ),
    );
  }

  void _placeOrder(BuildContext context, WidgetRef ref, int subtotalSatang) {
    // The chosen or default book entry. While the book is still loading, or
    // for an account with only the legacy free-text address, no id is sent
    // and the API uses the default entry or that legacy address.
    final book = ref.read(addressBookProvider).value;
    final address = book == null
        ? null
        : resolveCheckoutAddress(book, ref.read(checkoutAddressSelectionProvider));
    final hasLegacyAddress = ref.read(authProvider).user?.address?.trim().isNotEmpty == true;
    if (book != null && address == null && !hasLegacyAddress) {
      ref.read(appMessengerProvider).show(
            context,
            context.l10n.checkoutAddressRequired,
            action: SnackBarAction(
              label: context.l10n.addressAdd,
              onPressed: () => const AddressFormRoute().push<void>(context),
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
                  : checkoutCartItems(ref.read(cartProvider).value, selectedLineIds)
                      .map((item) => item.selection)
                      .toList(growable: false),
              sellerCouponCode: selection?.sellerCode,
              platformCouponCode: selection?.platformCode,
              addressId: address?.id,
            ),
      );
    }
  }
}

/// The cart lines a checkout covers: every line when [selectedLineIds] is
/// empty, otherwise only the selected ones.
List<CartItemModel> checkoutCartItems(CartModel? cart, List<String> selectedLineIds) {
  if (cart == null) return const <CartItemModel>[];
  if (selectedLineIds.isEmpty) return cart.items;
  return cart.selectedItems(selectedLineIds.toSet());
}

ProductVariantModel? _variantById(ProductModel? product, String? id) {
  if (product == null || id == null) return null;
  for (final variant in product.variants) {
    if (variant.id == id) return variant;
  }
  return null;
}

@visibleForTesting
class CheckoutProductSection extends StatelessWidget {
  const CheckoutProductSection({super.key, required this.lines});

  /// One [CheckoutLineTile] per product line being checked out.
  final List<Widget> lines;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) {
      return AppEmptyState(
        icon: Icons.shopping_bag_outlined,
        title: context.l10n.nothingToCheckout,
        message: context.l10n.addAProductBeforePlacingAn,
      );
    }
    return CheckoutSection(child: Column(children: lines));
  }
}

/// A product line in checkout: image, name, shop, option, price and quantity.
@visibleForTesting
class CheckoutLineTile extends ConsumerWidget {
  const CheckoutLineTile({
    super.key,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AppProductImage(image: image, width: 64, height: 64),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
                    Text(
                      [
                        sellerName.isEmpty ? context.l10n.seller : sellerName,
                        if (variantName.isNotEmpty) variantName,
                      ].join(' • '),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(price.asCurrency(moneyLocale(ref))),
          Text('x$quantity'),
        ],
      ),
    );
  }
}

@visibleForTesting
class CheckoutCouponSection extends ConsumerStatefulWidget {
  const CheckoutCouponSection({
    super.key,
    required this.subtotalSatang,
    required this.canApply,
    required this.onApply,
  });

  final int subtotalSatang;

  /// False while there is nothing to apply vouchers to.
  final bool canApply;

  /// Quotes the entered shop and platform codes against the checkout lines.
  final void Function(String sellerCode, String platformCode) onApply;

  @override
  ConsumerState<CheckoutCouponSection> createState() => _CheckoutCouponSectionState();
}

class _CheckoutCouponSectionState extends ConsumerState<CheckoutCouponSection> {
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
    return CheckoutSection(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.shopAndPlatformVouchers,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: sellerCode,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: context.l10n.shopVoucher,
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
                labelText: context.l10n.platformVoucher,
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
                onPressed: couponStack.isLoading || widget.subtotalSatang <= 0 || !widget.canApply
                    ? null
                    : _apply,
                child: couponStack.isLoading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(context.l10n.applyVouchers),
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

  void _apply() => widget.onApply(sellerCode.text, platformCode.text);
}

@visibleForTesting
class CheckoutSummary extends ConsumerWidget {
  const CheckoutSummary({
    super.key,
    required this.subtotal,
    required this.sellerDiscount,
    required this.platformDiscount,
    required this.shipping,
    required this.total,
  });

  final double subtotal;
  final double sellerDiscount;
  final double platformDiscount;

  /// Delivery for all shops; null while it is being quoted.
  final double? shipping;
  final double total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    return CheckoutSection(
      child: Column(
        children: [
          ListTile(
            title: Text(context.l10n.subtotal),
            trailing: Text(money.format(subtotal)),
          ),
          if (sellerDiscount > 0)
            ListTile(
              title: Text(
                context.l10n.shopVoucher,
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
                context.l10n.platformVoucher,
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
            key: AppWidgetKeys.checkoutShippingRow,
            title: Text(context.l10n.shippingLabel),
            trailing: Text(
              switch (shipping) {
                null => context.l10n.shippingCalculating,
                0 => context.l10n.shippingFree,
                final amount => money.format(amount),
              },
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text(context.l10n.total),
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

@visibleForTesting
class CheckoutFooter extends ConsumerWidget {
  const CheckoutFooter({
    super.key,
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
              '${context.l10n.total} ${total.asCurrency(moneyLocale(ref))}',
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
                      context.l10n.placeOrderPay,
                      textAlign: TextAlign.center,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

@visibleForTesting
class CheckoutSection extends StatelessWidget {
  const CheckoutSection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(child: child);
}
