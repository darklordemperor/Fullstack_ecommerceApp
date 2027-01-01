import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/checkout_address_section.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/order_note.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_flow_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_notes_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/shipping_quote_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/widgets/checkout_note_section.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/coupon_stack_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/delivery_window_line.dart';
import 'package:ecommerce_frontend/features/points/presentation/providers/points_provider.dart';
import 'package:ecommerce_frontend/features/points/presentation/widgets/checkout_points_tile.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_banner.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/providers/voucher_provider.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/widgets/voucher_suggestion_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Quotes the coupons; apply() keeps a refusal in the quote state it exposes.
Future<void> _quoteCoupons(
  WidgetRef ref,
  CouponSelectionModel selection,
  List<CouponQuoteLineModel> lines,
) async {
  try {
    await ref.read(couponStackProvider.notifier).apply(selection, lines);
  } on Exception catch (error) {
    debugPrint('Coupon quote failed: $error');
  }
}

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

  bool get _isBuyNow => productId != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The screen, not only the "Deliver to" card, keeps the address book
    // and the choice alive: the lazy list unbuilds the card when the customer
    // scrolls down to place the order, and with both auto-disposed the order
    // went to the default address.
    // The notes to the shops, for the same reason.
    ref
      ..watch(checkoutAddressProvider)
      ..watch(checkoutNotesProvider);
    ref.listen(checkoutFlowProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        // Another device may have spent the points.
        ref.invalidate(pointsWalletProvider);
        if (next.orderIds.isNotEmpty) {
          ref.invalidate(customerOrdersProvider);
          for (final orderId in next.orderIds) {
            ref.invalidate(customerOrderProvider(orderId));
          }
        }
        ref
            .read(appMessengerProvider)
            .show(
              context,
              next.orderIds.isEmpty
                  ? friendlyError(next.error ?? StateError('Checkout failed'), context.l10n)
                  : context.l10n.paymentDidNotFinishButYour,
              action: next.orderIds.isEmpty
                  ? null
                  : SnackBarAction(
                      label: context.l10n.viewOrder,
                      onPressed: () {
                        if (next.orderIds case [final only]) {
                          OrderDetailRoute(id: only).go(context);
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
        if (next.orderIds case [final only]) {
          OrderDetailRoute(id: only).go(context);
        } else {
          const OrdersRoute().go(context);
        }
      }
    });

    final submitting = ref.watch(checkoutFlowProvider.select((flow) => flow.isSubmitting));
    final directProduct = productId == null ? null : ref.watch(productDetailProvider(productId!));
    final cart = ref.watch(cartProvider);
    final selectedCartItems = checkoutCartItems(cart.value, selectedLineIds);
    final directVariant = _variantById(directProduct?.value, variantId);
    final directIsValid =
        directProduct?.value == null ||
        directProduct!.value!.variants.isEmpty ||
        directVariant != null;
    final subtotal = _isBuyNow
        ? (directProduct?.value?.priceNow(directVariant, quantity ?? 1) ?? 0) * (quantity ?? 1)
        : selectedCartItems.fold<double>(0, (sum, item) => sum + item.subtotal);
    final subtotalSatang = (subtotal * 100).round();
    final couponLines = _isBuyNow
        ? [
            if (directProduct?.value != null)
              CouponQuoteLineModel(
                productId: productId!,
                variantId: variantId ?? '',
                quantity: quantity ?? 1,
              ),
          ]
        : [
            for (final item in selectedCartItems)
              CouponQuoteLineModel(
                productId: item.productId,
                variantId: item.variantId,
                quantity: item.quantity,
              ),
          ];
    final couponStack = ref.watch(couponStackProvider);
    final quote = couponStack.value?.subtotalSatang == subtotalSatang ? couponStack.value : null;
    final sellerDiscount = (quote?.sellerDiscountSatang ?? 0) / 100;
    final platformDiscount = (quote?.platformDiscountSatang ?? 0) / 100;
    // Shops charge delivery per order; coupons never discount it.
    final linesKey = shippingQuoteKey([
      for (final line in couponLines)
        (productId: line.productId, variantId: line.variantId, quantity: line.quantity),
    ]);
    final shipping = ref.watch(shippingQuoteProvider(linesKey));
    final shippingBaht = (shipping.value?.shippingSatang ?? 0) / 100;
    final bundleDiscount = (shipping.value?.bundleDiscountSatang ?? 0) / 100;
    // A voucher quote's total is already without the bundle discount.
    final items = quote?.totalBaht ?? subtotal - bundleDiscount;
    final usablePoints =
        ref.watch(pointsWalletProvider).value?.usableFor((items * 100).round()) ?? 0;
    final points = ref.watch(spendPointsProvider) ? usablePoints : 0;
    final total = items - points + shippingBaht;
    final closedShops = shipping.value?.closedShops ?? const [];

    final shops = {
      if (directProduct?.value case final product?) product.sellerId: product.sellerName,
      if (!_isBuyNow)
        for (final item in selectedCartItems) item.sellerId: item.sellerName,
    };

    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(context.l10n.checkout)),
      bottomNavigationBar: CheckoutFooter(
        total: total,
        enabled:
            directIsValid &&
            !shipping.isLoading &&
            closedShops.isEmpty &&
            !ref.watch(offlineProvider),
        onPlaceOrder: () => _placeOrder(context, ref, subtotalSatang, points),
        isSubmitting: submitting,
      ),
      body: ResponsiveCenter(
        child: AppSectionedList(
          padding: const EdgeInsets.all(12),
          itemCount: closedShops.length,
          itemBuilder: (context, index) {
            final shop = closedShops[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ShopHolidayBanner(
                until: shop.holidayUntil!,
                shopName: shop.sellerName,
                message: context.l10n.shopHolidayCheckoutHelp,
              ),
            );
          },
          trailing: [
            const CheckoutAddressSection(),
            const SizedBox(height: 10),
            if (_isBuyNow)
              directProduct!.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => AppErrorState(
                  message: friendlyError(error, context.l10n),
                  onRetry: () => ref.invalidate(productDetailProvider(productId!)),
                ),
                data: (product) {
                  final variant = _variantById(product, variantId);
                  if (product.variants.isNotEmpty && variant == null) {
                    return AppErrorState(
                      message: context.l10n.checkoutVariantUnavailable,
                      onRetry: () => goBack(context),
                    );
                  }
                  return CheckoutProductSection(
                    lines: [
                      CheckoutLineTile(
                        name: product.name,
                        image: product.imageOf(variant),
                        price: product.priceNow(variant, quantity ?? 1),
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
                  message: friendlyError(error, context.l10n),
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
            if (shops.isNotEmpty) ...[
              const SizedBox(height: 10),
              CheckoutNoteSection(shops: shops),
            ],
            const SizedBox(height: 10),
            CheckoutSection(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(context.l10n.standardDelivery),
                    subtitle: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(context.l10n.domesticShipping),
                        if (shipping.value case final quote?)
                          for (final shop in quote.sellers)
                            if (shop.deliveryWindow case final window?)
                              DeliveryWindowLine(
                                window: window,
                                shopName: quote.sellers.length > 1 ? shop.sellerName : '',
                              ),
                      ],
                    ),
                    // Nothing until the shops' fees are known: "free" may be wrong.
                    trailing: shipping.hasValue
                        ? Text(
                            shippingBaht > 0
                                ? shippingBaht.asCurrency(ref.watch(moneyLocaleProvider))
                                : context.l10n.free,
                          )
                        : null,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(context.l10n.payment),
                    subtitle: Text(context.l10n.secureCashlessPayment),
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
              suggestion: ref.watch(
                voucherSuggestionProvider(linesKey).select((state) => state.value),
              ),
              onApply: (sellerCode, platformCode) {
                final selection = CouponSelectionModel.fromInputs(
                  sellerCode: sellerCode,
                  platformCode: platformCode,
                );
                if (!selection.hasCoupons) {
                  ref.read(couponStackProvider.notifier).clear();
                  return;
                }
                unawaited(_quoteCoupons(ref, selection, couponLines));
              },
            ),
            const SizedBox(height: 10),
            if (usablePoints > 0) ...[
              CheckoutPointsTile(usable: usablePoints),
              const SizedBox(height: 10),
            ],
            CheckoutSummary(
              subtotal: subtotal,
              bundleDiscount: bundleDiscount,
              sellerDiscount: sellerDiscount,
              platformDiscount: platformDiscount,
              points: points,
              shipping: shipping.isLoading ? null : shippingBaht,
              total: total,
            ),
          ],
        ),
      ),
    );
  }

  void _placeOrder(BuildContext context, WidgetRef ref, int subtotalSatang, int points) {
    // The chosen or default book entry. While the book is still loading, or
    // for an account with only the legacy free-text address, no id is sent
    // and the API uses the default entry or that legacy address.
    final book = ref.read(addressBookProvider).value;
    final address = ref.read(checkoutAddressProvider);
    final hasLegacyAddress = ref.read(authProvider).user?.address?.trim().isNotEmpty == true;
    if (book != null && address == null && !hasLegacyAddress) {
      ref
          .read(appMessengerProvider)
          .show(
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
    final notes = ref.read(checkoutNotesProvider);
    if (_isBuyNow) {
      unawaited(
        ref
            .read(checkoutFlowProvider.notifier)
            .buyNow(
              productId!,
              quantity ?? 1,
              variantId: variantId,
              sellerCouponCode: selection?.sellerCode,
              platformCouponCode: selection?.platformCode,
              addressId: address?.id,
              note: notes.values.firstOrNull?.trim() ?? '',
              points: points,
            ),
      );
    } else {
      final items = checkoutCartItems(ref.read(cartProvider).value, selectedLineIds);
      unawaited(
        ref
            .read(checkoutFlowProvider.notifier)
            .checkout(
              selectedLineIds.isEmpty
                  ? const <CartLineSelection>[]
                  : items.map((item) => item.selection).toList(growable: false),
              sellerCouponCode: selection?.sellerCode,
              platformCouponCode: selection?.platformCode,
              addressId: address?.id,
              notes: OrderNote.forSellers(notes, items.map((item) => item.sellerId)),
              points: points,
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
    return AppLineItemTile(
      image: image,
      name: name,
      meta: [
        if (sellerName.isEmpty) context.l10n.seller else sellerName,
        if (variantName.isNotEmpty) variantName,
      ].join(' • '),
      price: price.asCurrency(ref.watch(moneyLocaleProvider)),
      quantity: quantity,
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
    this.suggestion,
  });

  final int subtotalSatang;

  /// False while there is nothing to apply vouchers to.
  final bool canApply;

  /// The saved voucher that takes the most off this checkout.
  final VoucherSuggestion? suggestion;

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
    final active = couponStack.value?.subtotalSatang == widget.subtotalSatang
        ? couponStack.value
        : null;
    return CheckoutSection(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              context.l10n.shopAndPlatformVouchers,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
            ),
            if (widget.suggestion case final suggestion?
                when active?.selection.sellerCode != suggestion.voucher.voucher.code)
              VoucherSuggestionRow(
                suggestion: suggestion,
                onUse: couponStack.isLoading
                    ? null
                    : () {
                        sellerCode.text = suggestion.voucher.voucher.code;
                        _apply();
                      },
              ),
            const SizedBox(height: 10),
            TextField(
              controller: sellerCode,
              textCapitalization: .characters,
              decoration: InputDecoration(
                labelText: context.l10n.shopVoucher,
                hintText: context.l10n.shopCouponCodeHint,
                prefixIcon: const Icon(Icons.storefront_outlined),
              ),
              onSubmitted: (_) => _apply(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: platformCode,
              textCapitalization: .characters,
              decoration: InputDecoration(
                labelText: context.l10n.platformVoucher,
                hintText: context.l10n.platformCouponCodeHint,
                prefixIcon: const Icon(Icons.confirmation_number_outlined),
              ),
              onSubmitted: (_) => _apply(),
            ),
            if (couponStack.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  friendlyError(couponStack.error!, context.l10n),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: .infinity,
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
                        crossAxisAlignment: .start,
                        children: [
                          for (final application in active.applications)
                            Text(
                              context.l10n.checkoutVoucherSaving(
                                application.code,
                                application.discountBaht.toStringAsFixed(2),
                              ),
                              style: const TextStyle(fontWeight: .w800),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.checkoutRemoveVouchers,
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
    this.bundleDiscount = 0,
    required this.sellerDiscount,
    required this.platformDiscount,
    this.points = 0,
    required this.shipping,
    required this.total,
  });

  final double subtotal;
  final double bundleDiscount;
  final double sellerDiscount;
  final double platformDiscount;

  /// Points spent; each is worth one baht.
  final int points;

  /// Delivery for all shops; null while it is being quoted.
  final double? shipping;
  final double total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moneyLocale = ref.watch(moneyLocaleProvider);
    return CheckoutSection(
      child: Column(
        children: [
          ListTile(
            title: Text(context.l10n.subtotal),
            trailing: Text(subtotal.asCurrency(moneyLocale)),
          ),
          if (bundleDiscount > 0)
            ListTile(
              key: AppWidgetKeys.checkoutBundleRow,
              title: Text(context.l10n.bundleDiscount),
              trailing: Text(
                '-${bundleDiscount.asCurrency(moneyLocale)}',
                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: .w900),
              ),
            ),
          if (sellerDiscount > 0)
            ListTile(
              title: Text(context.l10n.shopVoucher),
              trailing: Text(
                '-${sellerDiscount.asCurrency(moneyLocale)}',
                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: .w900),
              ),
            ),
          if (platformDiscount > 0)
            ListTile(
              title: Text(context.l10n.platformVoucher),
              trailing: Text(
                '-${platformDiscount.asCurrency(moneyLocale)}',
                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: .w900),
              ),
            ),
          if (points > 0)
            ListTile(
              key: AppWidgetKeys.checkoutPointsRow,
              title: Text(context.l10n.pointsTitle),
              trailing: Text(
                '-${points.toDouble().asCurrency(moneyLocale)}',
                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: .w900),
              ),
            ),
          ListTile(
            key: AppWidgetKeys.checkoutShippingRow,
            title: Text(context.l10n.shippingLabel),
            trailing: Text(switch (shipping) {
              null => context.l10n.shippingCalculating,
              0 => context.l10n.shippingFree,
              final amount => amount.asCurrency(moneyLocale),
            }),
          ),
          const Divider(height: 1),
          ListTile(
            title: Text(context.l10n.total),
            trailing: Text(
              total.asCurrency(moneyLocale),
              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: .w900),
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
    return AppActionBar(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          AppTotalRow(
            label: context.l10n.total,
            amount: total.asCurrency(ref.watch(moneyLocaleProvider)),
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
                : Text(context.l10n.placeOrderPay, textAlign: .center),
          ),
        ],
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
