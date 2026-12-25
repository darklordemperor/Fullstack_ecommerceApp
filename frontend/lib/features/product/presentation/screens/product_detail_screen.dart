import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/flash_sale_widgets.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/content_report_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_vote_widgets.dart';
import 'package:ecommerce_frontend/features/recommendation/presentation/widgets/recommendation_sections.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_banner.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int quantity = 1;
  String? selectedVariantId;

  @override
  void initState() {
    super.initState();
    unawaited(.microtask(_recordViewIfAuthenticated));
  }

  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productDetailProvider(widget.id));
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final wishlist = loggedIn ? ref.watch(wishlistStatusProvider(widget.id)) : null;
    final cartCount = loggedIn ? ref.watch(cartProvider.select((cart) => cart.value?.count)) : null;
    final shareState = ref.watch(marketplaceShareControllerProvider);
    final item = product.value;
    final selectedVariant = _selectedVariant(item);
    final requiresVariant = item?.variants.isNotEmpty ?? false;
    final displayStock = selectedVariant?.stock ?? item?.stock ?? 0;
    final canPurchase =
        item != null && (!requiresVariant || selectedVariant != null) && displayStock > 0;

    ref.listen(
      growthMutationProvider.select(
        (state) => (
          state.errorSerialFor(.wishlist),
          state.errorSerialFor(.review),
          state.errorSerialFor(.restockAlert),
        ),
      ),
      (previous, next) {
        final old = previous ?? (0, 0, 0);
        if (next == old) return;
        final mutation = ref.read(growthMutationProvider);
        final operation = switch (next) {
          (_, final review, _) when review > old.$2 => GrowthOperation.review,
          (_, _, final restock) when restock > old.$3 => GrowthOperation.restockAlert,
          _ => GrowthOperation.wishlist,
        };
        // A refused restock alert usually means stock came back: show it.
        if (operation == .restockAlert) {
          ref.invalidate(productDetailProvider(widget.id));
        }
        final error = mutation.errorFor(operation) ?? StateError('Action failed');
        ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
      },
    );

    ref.listen(productQuestionMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        final error = next.error ?? StateError('Question failed');
        ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
      }
      if (next.askedSerial != (previous?.askedSerial ?? 0)) {
        ref.read(appMessengerProvider).show(context, context.l10n.questionPosted);
      }
    });

    ref.listen(contentReportMutationProvider, (previous, next) {
      final messenger = ref.read(appMessengerProvider);
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        messenger.show(context, contentReportError(context.l10n, next.error));
      }
      if (next.sentSerial != (previous?.sentSerial ?? 0)) {
        messenger.show(context, context.l10n.reportSent);
      }
    });

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous?.isLoggedIn != true && next.isLoggedIn) {
        unawaited(_recordViewIfAuthenticated());
      }
    });
    ref.listen(marketplaceShareControllerProvider, (previous, next) {
      final error = next.error;
      if (error == null || previous?.error == error) return;
      final message = error.toString().replaceFirst('Bad state: ', '');
      ref.read(appMessengerProvider).show(context, message);
    });

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.productDetail),
        actions: [
          IconButton(
            tooltip: context.l10n.shareProduct,
            onPressed: item == null || shareState.isLoading
                ? null
                : () => ref
                      .read(marketplaceShareControllerProvider.notifier)
                      .shareProduct(
                        productId: item.id,
                        productName: item.name,
                        origin: shareOriginForContext(context),
                      ),
            icon: shareState.isLoading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            tooltip: wishlist?.value == true
                ? context.l10n.removeFromWishlist
                : context.l10n.addToWishlist,
            onPressed: switch (wishlist?.value) {
              _ when !loggedIn => _goToLogin,
              null => null,
              final wishlisted =>
                () => ref
                    .read(growthMutationProvider.notifier)
                    .toggleWishlist(widget.id, wishlisted: wishlisted),
            },
            icon: Icon(
              wishlist?.value == true ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            ),
          ),
          if (loggedIn)
            AppCountBadge(
              count: switch (cartCount) {
                final count? => count,
                null => 0,
              },
              child: IconButton(
                key: AppWidgetKeys.productCartButton,
                tooltip: context.l10n.cart,
                onPressed: () => const CartRoute().go(context),
                icon: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
        ],
      ),
      bottomNavigationBar: item == null
          ? null
          : ProductPurchaseBar(
              sellerId: item.sellerId,
              enabled: canPurchase,
              needsSelection: requiresVariant && selectedVariant == null,
              onAdd: () => _addToCart(selectedVariant),
              onBuy: () => _buyNow(selectedVariant),
            ),
      body: ResponsiveCenter(
        child: product.when(
          loading: () => const AppSkeletonDetail(),
          error: (error, _) => AppErrorState(
            message: friendlyError(error, context.l10n),
            onRetry: () => ref.invalidate(productDetailProvider(widget.id)),
          ),
          data: (_) => ProductDetailBody(
            productId: widget.id,
            selectedVariantId: selectedVariantId,
            quantity: quantity,
            onVariantSelected: (id) => setState(() {
              selectedVariantId = id;
              quantity = 1;
            }),
            onDecrease: () => setState(() => quantity--),
            onIncrease: () => setState(() => quantity++),
            onWriteReview: () => _writeReview(widget.id),
            onSignInRequired: _goToLogin,
            onAskQuestion: _askQuestion,
            onReportReview: (id) => _report(.review, id),
            onReportQuestion: (id) => _report(.question, id),
          ),
        ),
      ),
    );
  }

  ProductVariantModel? _selectedVariant(ProductModel? product) =>
      productVariantWithId(product, selectedVariantId);

  Future<void> _tapFeedback() async {
    try {
      await HapticFeedback.lightImpact();
    } on Exception catch (error) {
      debugPrint('Haptic feedback failed: $error');
    }
  }

  Future<void> _addToCart(ProductVariantModel? variant) async {
    final context = this.context;
    if (!_isAuthenticated()) return;
    final messenger = ref.read(appMessengerProvider).of(context);
    try {
      await ref.read(cartProvider.notifier).add(widget.id, quantity, variantId: variant?.id);
      if (!context.mounted) return;
      unawaited(_tapFeedback());
      messenger.show(context.l10n.addedToCart);
    } catch (error) {
      if (!context.mounted) return;
      messenger.show(friendlyError(error, context.l10n));
    }
  }

  void _buyNow(ProductVariantModel? variant) {
    if (!_isAuthenticated()) return;
    unawaited(
      CheckoutRoute(
        productId: widget.id,
        quantity: quantity,
        variantId: variant?.id,
      ).push<void>(context),
    );
  }

  Future<void> _writeReview(String productId) async {
    if (!_isAuthenticated()) return;
    final draft = await ProductReviewDialog.open(context, productId);
    if (draft == null) return;
    await ref
        .read(growthMutationProvider.notifier)
        .submitReview(productId, draft.rating, draft.title, draft.body, photos: draft.photos);
  }

  Future<void> _report(ContentReportTarget target, String id) async {
    final context = this.context;
    if (!_isAuthenticated()) return;
    final draft = await ContentReportDialog.show(context, target);
    if (!context.mounted) return;
    if (draft == null) return;
    await ref.read(contentReportMutationProvider.notifier).report(target, id, draft);
  }

  Future<void> _askQuestion() async {
    if (!_isAuthenticated()) return;
    final l10n = context.l10n;
    final question = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'ask-product-question'),
      builder: (_) => ProductTextEntryDialog(
        title: l10n.askAQuestion,
        label: l10n.questionFieldLabel,
        hint: l10n.questionFieldHint,
        minLength: 10,
        maxLength: 500,
      ),
    );
    if (question == null) return;
    await ref.read(productQuestionMutationProvider.notifier).ask(widget.id, question);
  }

  Future<void> _recordViewIfAuthenticated() async {
    if (!ref.read(authProvider).isLoggedIn) return;
    await ref.read(growthMutationProvider.notifier).recordView(widget.id);
  }

  bool _isAuthenticated() {
    if (ref.read(authProvider).isLoggedIn) return true;
    _goToLogin();
    return false;
  }

  void _goToLogin() {
    final next = ProductDetailRoute(id: widget.id).location;
    LoginRoute(next: next).go(context);
  }
}

/// The variant of [product] with [id], or null when there is none.
ProductVariantModel? productVariantWithId(ProductModel? product, String? id) {
  if (product == null || id == null) return null;
  for (final variant in product.variants) {
    if (variant.id == id) return variant;
  }
  return null;
}

/// Product page content: gallery, price, options, quantity, seller,
/// description and reviews. The screen owns the option and quantity choice.
@visibleForTesting
class ProductDetailBody extends ConsumerWidget {
  const ProductDetailBody({
    super.key,
    required this.productId,
    required this.selectedVariantId,
    required this.quantity,
    required this.onVariantSelected,
    required this.onDecrease,
    required this.onIncrease,
    required this.onWriteReview,
    required this.onSignInRequired,
    required this.onAskQuestion,
    required this.onReportReview,
    required this.onReportQuestion,
  });

  final String productId;
  final String? selectedVariantId;
  final int quantity;
  final ValueChanged<String> onVariantSelected;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onWriteReview;
  final VoidCallback onSignInRequired;
  final VoidCallback onAskQuestion;
  final ValueChanged<String> onReportReview;
  final ValueChanged<String> onReportQuestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(productDetailProvider(productId)).value;
    if (item == null) return const SizedBox.shrink();
    final images = item.images.isEmpty ? [item.mainImage] : item.images;
    final selectedVariant = productVariantWithId(item, selectedVariantId);
    final regularPrice = selectedVariant?.price ?? item.price;
    final displayPrice = item.priceNow(selectedVariant);
    final sale = item.flashSale;
    final displayStock = selectedVariant?.stock ?? item.stock;
    final moneyLocale = ref.watch(moneyLocaleProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final imageWidth = wide ? constraints.maxWidth * .48 : constraints.maxWidth;
        final detailsWidth = wide ? constraints.maxWidth * .52 : constraints.maxWidth;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Flex(
              direction: wide ? .horizontal : .vertical,
              crossAxisAlignment: .start,
              children: [
                SizedBox(
                  width: imageWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: ProductImageGallery(
                      images: images,
                      semanticLabel: item.name,
                      heroTag: AppHeroTags.productImage(item.id),
                      soldOut: displayStock <= 0,
                    ),
                  ),
                ),
                SizedBox(
                  width: detailsWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(
                          item.name,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: .w900),
                        ),
                        const SizedBox(height: 8),
                        AppGradientText(
                          displayPrice.asCurrency(moneyLocale),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: .w900),
                        ),
                        if (sale != null) ...[
                          Semantics(
                            label: context.l10n.flashSaleRegularPrice(
                              regularPrice.asCurrency(moneyLocale),
                            ),
                            excludeSemantics: true,
                            child: Text(
                              regularPrice.asCurrency(moneyLocale),
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                decoration: .lineThrough,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          FlashSaleBanner(
                            discountPercent: sale.discountPercent,
                            endsAt: sale.endsAt,
                            remainingUnits: sale.remainingUnits,
                            soldShare: sale.soldShare,
                            perCustomerLimit: sale.perCustomerLimit,
                          ),
                        ],
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ProductMetaChip(
                              icon: Icons.storefront_outlined,
                              label: item.sellerName,
                              onTap: () =>
                                  SellerProfileRoute(seller: item.sellerId).push<void>(context),
                            ),
                            ProductMetaChip(
                              icon: Icons.inventory_2_outlined,
                              label: displayStock > 0
                                  ? context.l10n.stockCount(displayStock)
                                  : context.l10n.outOfStock,
                            ),
                            ProductMetaChip(
                              icon: Icons.category_outlined,
                              label: categoryLabel(context, item.category),
                              highlighted: true,
                            ),
                            if (item.ratingCount > 0)
                              ProductMetaChip(
                                icon: Icons.star_rounded,
                                label:
                                    '${item.ratingAverage.toStringAsFixed(1)} (${item.ratingCount})',
                                highlighted: true,
                              ),
                            if (item.wishlistCount > 0)
                              ProductMetaChip(
                                icon: Icons.favorite_outline_rounded,
                                label: context.l10n.savedCount(item.wishlistCount),
                              ),
                            if (item.uniqueViewCount > 0)
                              ProductMetaChip(
                                icon: Icons.visibility_outlined,
                                label: context.l10n.viewCount(item.uniqueViewCount),
                              ),
                          ],
                        ),
                        if (item.variants.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          Text(
                            context.l10n.chooseAnOption,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: .w900),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final option in item.variants)
                                ChoiceChip(
                                  label: Text(
                                    '${option.name} • ${option.price.asCurrency(moneyLocale)}',
                                  ),
                                  selected: selectedVariantId == option.id,
                                  onSelected: option.isAvailable
                                      ? (_) => onVariantSelected(option.id)
                                      : null,
                                ),
                            ],
                          ),
                          if (selectedVariantId == null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                context.l10n.selectAnAvailableOptionBeforePurchasing,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: .w700,
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: 18),
                        if (displayStock > 0)
                          ProductQuantityStepper(
                            value: quantity,
                            canDecrease: quantity > 1,
                            canIncrease: quantity < displayStock && quantity < 99,
                            onDecrease: onDecrease,
                            onIncrease: onIncrease,
                          )
                        else
                          AppInfoPanel(
                            key: AppWidgetKeys.productOutOfStock,
                            child: Column(
                              crossAxisAlignment: .stretch,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.remove_shopping_cart_outlined,
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                    AppSpace.gapMd,
                                    Expanded(child: Text(context.l10n.outOfStockHint)),
                                  ],
                                ),
                                // Alerts are per product: a sold-out size of a
                                // product that still has stock gets no button.
                                if (item.stock <= 0) ...[
                                  AppSpace.gapMd,
                                  RestockAlertControl(
                                    productId: item.id,
                                    onSignInRequired: onSignInRequired,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        const SizedBox(height: 18),
                        ProductSellerCard(productId: item.id, sellerKey: item.sellerId),
                        const SizedBox(height: 18),
                        AppInfoPanel(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: .start,
                            children: [
                              Text(
                                context.l10n.description,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: .w900),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                item.description.trim().isEmpty
                                    ? context.l10n.noProductDescriptionHasBeenAdded
                                    : item.description.trim(),
                                style: const TextStyle(height: 1.55),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        ProductReviewsSection(
                          productId: item.id,
                          onWriteReview: onWriteReview,
                          onReport: onReportReview,
                        ),
                        const SizedBox(height: 18),
                        ProductQuestionsSection(
                          productId: item.id,
                          onAskQuestion: onAskQuestion,
                          onReport: onReportQuestion,
                        ),
                        const SizedBox(height: 18),
                        RelatedProductsSection(productId: item.id),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Swipeable product photos with a "page of pages" badge.
/// "Notify me" for a sold-out product: guests are sent to sign in, signed-in
/// customers start or stop waiting for it to be back in stock.
class RestockAlertControl extends ConsumerWidget {
  const RestockAlertControl({super.key, required this.productId, required this.onSignInRequired});

  final String productId;
  final VoidCallback onSignInRequired;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    if (!loggedIn) {
      return FilledButton.tonalIcon(
        key: AppWidgetKeys.productRestockNotifyButton,
        onPressed: onSignInRequired,
        icon: const Icon(Icons.notifications_active_outlined),
        label: Text(l10n.restockAlertNotifyMe),
      );
    }
    final status = ref.watch(restockAlertStatusProvider(productId));
    final busy = ref.watch(
      growthMutationProvider.select((state) => state.isRunning(.restockAlert)),
    );
    void toggle({required bool subscribed}) => unawaited(
      ref
          .read(growthMutationProvider.notifier)
          .toggleRestockAlert(productId, subscribed: subscribed),
    );
    return switch (status.value) {
      true => Row(
        children: [
          Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary),
          AppSpace.gapMd,
          Expanded(
            child: Text(l10n.restockAlertSubscribed, style: const TextStyle(fontWeight: .w700)),
          ),
          TextButton(
            key: AppWidgetKeys.productRestockCancelButton,
            onPressed: busy ? null : () => toggle(subscribed: true),
            child: Text(l10n.restockAlertCancel),
          ),
        ],
      ),
      final subscribed => FilledButton.tonalIcon(
        key: AppWidgetKeys.productRestockNotifyButton,
        // Disabled until the status is known and while a change is saving.
        onPressed: subscribed == null || busy ? null : () => toggle(subscribed: false),
        icon: const Icon(Icons.notifications_active_outlined),
        label: Text(l10n.restockAlertNotifyMe),
      ),
    };
  }
}

@visibleForTesting
class ProductImageGallery extends StatefulWidget {
  const ProductImageGallery({
    super.key,
    required this.images,
    required this.semanticLabel,
    required this.heroTag,
    this.soldOut = false,
  });

  final List<String> images;
  final String semanticLabel;

  /// Shared with the product card that opened this page.
  final String heroTag;
  final bool soldOut;

  @override
  State<ProductImageGallery> createState() => _ProductImageGalleryState();
}

class _ProductImageGalleryState extends State<ProductImageGallery> {
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(.circular(26)),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: PageView.builder(
              itemCount: images.length,
              onPageChanged: (value) => setState(() => page = value),
              itemBuilder: (_, index) {
                final image = AppProductImage(
                  image: images[index],
                  semanticLabel: widget.semanticLabel,
                );
                // The first photo continues the product card's image.
                return index == 0 ? Hero(tag: widget.heroTag, child: image) : image;
              },
            ),
          ),
        ),
        if (widget.soldOut)
          PositionedDirectional(
            start: AppSpace.md,
            top: AppSpace.md,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error,
                borderRadius: AppRadius.brPill,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
                child: Text(
                  context.l10n.outOfStock,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: Theme.of(context).colorScheme.onError, fontWeight: .w900),
                ),
              ),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .6),
              borderRadius: AppRadius.brPill,
            ),
            child: Text(
              '${page + 1}/${images.length}',
              style: const TextStyle(color: Colors.white, fontWeight: .w800),
            ),
          ),
        ),
      ],
    );
  }
}

@visibleForTesting
class ProductPurchaseBar extends ConsumerWidget {
  const ProductPurchaseBar({
    super.key,
    required this.sellerId,
    required this.enabled,
    required this.needsSelection,
    required this.onAdd,
    required this.onBuy,
  });

  final String sellerId;
  final bool enabled;
  final bool needsSelection;
  final VoidCallback onAdd;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Adding to the cart stays possible: the shop may be back before checkout.
    final (until, message) = ref.watch(
      productSellerSummaryProvider(sellerId).select(
        (summary) =>
            (summary.value?.profile.holidayUntil, summary.value?.profile.holidayMessage ?? ''),
      ),
    );
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 22, offset: Offset(0, -8)),
          ],
        ),
        child: Column(
          mainAxisSize: .min,
          children: [
            if (until != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ShopHolidayBanner(until: until, message: message),
              ),
            if (needsSelection)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  context.l10n.chooseAnOptionToContinue,
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: .w800),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: AppWidgetKeys.productAddToCartButton,
                    onPressed: enabled ? onAdd : null,
                    child: Text(context.l10n.addToCart),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: enabled && until == null ? onBuy : null,
                    child: Text(context.l10n.buyNow),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProductSellerCard extends ConsumerWidget {
  const ProductSellerCard({super.key, required this.productId, required this.sellerKey});

  final String productId;
  final String sellerKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = productSellerSummaryProvider(sellerKey);
    final summary = ref.watch(provider);
    final data = summary.value;
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final currentUserId = ref.watch(authProvider.select((state) => state.user?.id));

    ref.listen(provider.select((value) => value.value?.actionErrorSerial ?? 0), (previous, next) {
      if (next <= (previous ?? 0)) return;
      final error = ref.read(provider).value?.actionError;
      if (error == null) return;
      ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
    });

    if (summary.hasError && data == null) {
      return AppInfoPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(context.l10n.sellerInfoUnavailable, style: const TextStyle(fontWeight: .w900)),
            const SizedBox(height: 8),
            Text(context.l10n.sellerSummaryError),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(provider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.l10n.retry),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _viewShop(context),
                  icon: const Icon(Icons.storefront_outlined),
                  label: Text(context.l10n.viewShop),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (data == null) {
      return AppInfoPanel(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 14),
            Expanded(child: Text(context.l10n.sellerProfileLoading)),
          ],
        ),
      );
    }

    final profile = data.profile;
    final following = data.followStatus?.following == true;
    final colors = Theme.of(context).colorScheme;
    return AppInfoPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              Container(
                width: 60,
                height: 60,
                clipBehavior: .antiAlias,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: const BorderRadius.all(.circular(18)),
                ),
                child: profile.logoUrl == null
                    ? Center(
                        child: Text(
                          profile.shopName.characters.firstOrNull?.toUpperCase() ??
                              context.l10n.shopInitialFallback,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: colors.onPrimaryContainer, fontWeight: .w900),
                        ),
                      )
                    : AppProductImage(
                        image: profile.logoUrl!,
                        semanticLabel: context.l10n.shopLogoLabel(profile.shopName),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.shopName,
                            maxLines: 2,
                            overflow: .ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: .w900),
                          ),
                        ),
                        if (profile.verified) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.verified_rounded, color: colors.primary, size: 20),
                        ],
                      ],
                    ),
                    if (profile.location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        profile.location,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.shopFollowersProducts(
                        profile.followerCount.asCompact(ref.watch(moneyLocaleProvider)),
                        profile.productCount.asCompact(ref.watch(moneyLocaleProvider)),
                      ),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant, fontWeight: .w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(profile.description, maxLines: 2, overflow: .ellipsis),
          ],
          if (data.followStatus?.rewardCouponCode.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              context.l10n.followerRewardCode(data.followStatus!.rewardCouponCode),
              style: TextStyle(color: colors.primary, fontWeight: .w900),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _viewShop(context),
                  icon: const Icon(Icons.storefront_outlined),
                  label: Text(context.l10n.viewShop),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: data.followInProgress ? null : () => _follow(context, ref, loggedIn),
                  icon: data.followInProgress
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(following ? Icons.check_rounded : Icons.add_rounded),
                  label: Text(following ? context.l10n.followingShop : context.l10n.followShop),
                ),
              ),
            ],
          ),
          if (profile.sellerId != currentUserId) ...[
            const SizedBox(height: 10),
            ProductChatButton(
              productId: productId,
              sellerId: profile.sellerId,
              shopName: profile.shopName,
            ),
          ],
        ],
      ),
    );
  }

  void _viewShop(BuildContext context) {
    unawaited(SellerProfileRoute(seller: sellerKey).push<void>(context));
  }

  void _follow(BuildContext context, WidgetRef ref, bool loggedIn) {
    if (!loggedIn) {
      final next = ProductDetailRoute(id: productId).location;
      LoginRoute(next: next).go(context);
      return;
    }
    unawaited(ref.read(productSellerSummaryProvider(sellerKey).notifier).toggleFollow());
  }
}

class ProductReviewsSection extends ConsumerWidget {
  const ProductReviewsSection({
    super.key,
    required this.productId,
    required this.onWriteReview,
    this.onReport,
  });

  final String productId;
  final VoidCallback onWriteReview;

  /// Reports a review by id; null hides the report buttons.
  final ValueChanged<String>? onReport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewsProvider(productId));
    final filtered = !ref.watch(productReviewFilterProvider(productId)).isEmpty;
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final eligibility = loggedIn ? ref.watch(reviewEligibilityProvider(productId)) : null;
    final access = reviewAccessOf(
      loggedIn: loggedIn,
      checking: eligibility == null || eligibility.isLoading,
      failed: eligibility?.hasError == true,
      eligible: eligibility?.value?.eligible == true,
    );
    return AppInfoPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            context.l10n.verifiedReviews,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _reviewAction(context, ref, access),
              icon: Icon(reviewAccessIcon(access)),
              label: Text(reviewAccessLabel(context.l10n, access)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            reviewAccessMessage(context.l10n, access),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          reviews.when(
            // The chips stay in place while another choice loads.
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, context.l10n),
              onRetry: () => ref.invalidate(reviewsProvider(productId)),
            ),
            data: (page) {
              if (page.items.isEmpty && !filtered) {
                return Text(context.l10n.noReviewsYet);
              }
              return Column(
                crossAxisAlignment: .start,
                children: [
                  if (page.count > 1) ...[
                    ReviewOrderBar(productId: productId),
                    ReviewFilterBar(productId: productId, page: page),
                  ],
                  if (page.items.isEmpty) ...[
                    Text(context.l10n.reviewFilterEmpty),
                    TextButton(
                      onPressed: () =>
                          ref.read(productReviewFilterProvider(productId).notifier).clear(),
                      child: Text(context.l10n.reviewFilterClear),
                    ),
                  ],
                  for (final review in filtered ? page.items : page.items.take(5))
                    ProductReviewTile(
                      customerName: review.customerName,
                      verifiedPurchase: review.verifiedPurchase,
                      rating: review.rating,
                      title: review.title,
                      body: review.body,
                      photoUrls: [for (final photo in review.photos) photo.url],
                      thumbnailUrls: [for (final photo in review.photos) photo.thumbnailUrl],
                      sellerReply: review.sellerReply,
                      reportButtonKey: AppWidgetKeys.reviewReport(review.id),
                      onReport: switch (onReport) {
                        final report? when review.id.isNotEmpty => () => report(review.id),
                        _ => null,
                      },
                      footer: ReviewHelpfulButton(productId: productId, review: review),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  VoidCallback? _reviewAction(BuildContext context, WidgetRef ref, ReviewAccess access) {
    return switch (access) {
      .signedOut => () {
        final next = ProductDetailRoute(id: productId).location;
        LoginRoute(next: next).go(context);
      },
      .checking || .locked => null,
      .failed => () => ref.invalidate(reviewEligibilityProvider(productId)),
      .eligible => onWriteReview,
    };
  }
}

/// Whether the signed-in customer may review a product.
enum ReviewAccess { signedOut, checking, failed, locked, eligible }

ReviewAccess reviewAccessOf({
  required bool loggedIn,
  required bool checking,
  required bool failed,
  required bool eligible,
}) {
  if (!loggedIn) return .signedOut;
  if (checking) return .checking;
  if (failed) return .failed;
  return eligible ? .eligible : .locked;
}

IconData reviewAccessIcon(ReviewAccess access) => switch (access) {
  .signedOut => Icons.login_rounded,
  .failed => Icons.refresh_rounded,
  .checking || .locked => Icons.lock_outline_rounded,
  .eligible => Icons.rate_review_outlined,
};

String reviewAccessLabel(AppLocalizations l10n, ReviewAccess access) => switch (access) {
  .signedOut => l10n.reviewSignInToReview,
  .checking => l10n.reviewCheckingPurchase,
  .failed => l10n.reviewCheckAgain,
  .locked => l10n.reviewDeliveredOrdersOnly,
  .eligible => l10n.reviewWriteReview,
};

String reviewAccessMessage(AppLocalizations l10n, ReviewAccess access) => switch (access) {
  .signedOut => l10n.reviewAccessSignedOut,
  .checking => l10n.reviewAccessChecking,
  .failed => l10n.reviewAccessFailed,
  .eligible => l10n.reviewAccessEligible,
  .locked => l10n.reviewAccessLocked,
};

@visibleForTesting
class ProductReviewTile extends StatelessWidget {
  const ProductReviewTile({
    super.key,
    required this.customerName,
    required this.verifiedPurchase,
    required this.rating,
    required this.title,
    required this.body,
    this.photoUrls = const [],
    this.thumbnailUrls = const [],
    this.sellerReply,
    this.onReport,
    this.reportButtonKey,
    this.footer,
  });

  final String customerName;
  final bool verifiedPurchase;
  final int rating;
  final String title;
  final String body;
  final List<String> photoUrls;
  final List<String> thumbnailUrls;

  /// The shop's public reply; null without one.
  final String? sellerReply;

  /// Opens the report dialog; null hides the button.
  final VoidCallback? onReport;
  final Key? reportButtonKey;

  /// Below the review, such as the "helpful" button.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(customerName, style: const TextStyle(fontWeight: .w900)),
              ),
              if (verifiedPurchase)
                Chip(
                  avatar: const Icon(Icons.verified_rounded, size: 16),
                  label: Text(context.l10n.verifiedPurchase),
                ),
              if (onReport case final report?)
                ContentReportButton(key: reportButtonKey, onPressed: report),
            ],
          ),
          Row(
            children: [
              for (int star = 0; star < 5; star++)
                Icon(
                  star < rating ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(title, style: const TextStyle(fontWeight: .w800)),
          ],
          if (body.isNotEmpty) ...[const SizedBox(height: 4), Text(body)],
          if (thumbnailUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            ReviewPhotoStrip(photoUrls: photoUrls, thumbnailUrls: thumbnailUrls),
          ],
          if (sellerReply case final reply?) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    context.l10n.shopReplyLabel,
                    style: TextStyle(
                      fontWeight: .w800,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  Text(reply),
                ],
              ),
            ),
          ],
          ?footer,
          const Divider(height: 24),
        ],
      ),
    );
  }
}

@visibleForTesting
class ProductMetaChip extends StatelessWidget {
  const ProductMetaChip({
    super.key,
    required this.icon,
    required this.label,
    this.highlighted = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = highlighted ? colors.primary : colors.onSurfaceVariant;
    final chip = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: highlighted ? colors.primary.withValues(alpha: .1) : colors.surfaceContainerHighest,
        borderRadius: AppRadius.brPill,
        border: Border.fromBorderSide(BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: .ellipsis,
              style: TextStyle(color: foreground, fontWeight: .w800, fontSize: 12),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, borderRadius: .circular(999), child: chip),
      ),
    );
  }
}

class ProductQuantityStepper extends StatelessWidget {
  const ProductQuantityStepper({
    super.key,
    required this.value,
    required this.canDecrease,
    required this.canIncrease,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int value;
  final bool canDecrease;
  final bool canIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: .min,
      children: [
        IconButton.filledTonal(
          tooltip: l10n.decreaseQuantity,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: canDecrease ? onDecrease : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 52,
          child: Text(
            '$value',
            textAlign: .center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
          ),
        ),
        IconButton.filledTonal(
          tooltip: l10n.increaseQuantity,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: canIncrease ? onIncrease : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

/// "Chat with shop": asks for the first message, writes it with this
/// product attached and opens the conversation. Signed-out shoppers go to
/// sign-in first.
class ProductChatButton extends ConsumerWidget {
  const ProductChatButton({
    super.key,
    required this.productId,
    required this.sellerId,
    required this.shopName,
  });

  final String productId;
  final String sellerId;
  final String shopName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final starting = ref.watch(chatStartProvider.select((state) => state.running));
    return SizedBox(
      width: .infinity,
      child: TextButton.icon(
        key: AppWidgetKeys.productChatWithShopButton,
        onPressed: starting ? null : () => unawaited(_start(context, ref)),
        icon: const Icon(Icons.chat_bubble_outline_rounded),
        label: Text(context.l10n.chatWithShop),
      ),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    if (!ref.read(authProvider).isLoggedIn) {
      LoginRoute(next: ProductDetailRoute(id: productId).location).go(context);
      return;
    }
    final l10n = context.l10n;
    final body = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'start-shop-chat'),
      builder: (_) => ProductTextEntryDialog(
        title: l10n.chatMessageShop(shopName),
        label: l10n.chatMessageLabel,
        hint: l10n.chatMessageHint,
        minLength: 1,
        maxLength: 1000,
      ),
    );
    if (body == null || !context.mounted) return;
    final conversation = await ref
        .read(chatStartProvider.notifier)
        .start(sellerId: sellerId, body: body, productId: productId);
    if (!context.mounted) return;
    if (conversation == null) {
      final error = ref.read(chatStartProvider).error;
      if (error != null) ref.read(appMessengerProvider).show(context, friendlyError(error, l10n));
      return;
    }
    unawaited(ChatRoute(id: conversation.id, title: shopName).push<void>(context));
  }
}
