import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/content_report_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/opened_product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_detail_body.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_preview_body.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_purchase_bar.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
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
    final cartCount = loggedIn
        ? ref.watch(tabBadgesProvider.select((tabs) => tabs.cartProducts))
        : null;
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
        final (_, oldReview, oldRestock) = old;
        final mutation = ref.read(growthMutationProvider);
        final operation = switch (next) {
          (_, final review, _) when review > oldReview => GrowthOperation.review,
          (_, _, final restock) when restock > oldRestock => GrowthOperation.restockAlert,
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
          loading: () => switch (ref.read(openedProductProvider)) {
            final preview? when preview.id == widget.id => ProductPreviewBody(preview: preview),
            _ => const AppSkeletonDetail(),
          },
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
