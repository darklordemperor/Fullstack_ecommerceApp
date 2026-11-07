import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int quantity = 1;
  int imagePage = 0;
  String? selectedVariantId;

  @override
  void initState() {
    super.initState();
    unawaited(Future<void>.microtask(_recordViewIfAuthenticated));
  }

  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productDetailProvider(widget.id));
    final loggedIn = ref.watch(
      authProvider.select((state) => state.isLoggedIn),
    );
    final wishlist = loggedIn ? ref.watch(wishlistStatusProvider(widget.id)) : null;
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
          state.errorSerialFor(GrowthOperation.wishlist),
          state.errorSerialFor(GrowthOperation.review),
        ),
      ),
      (previous, next) {
        final old = previous ?? (0, 0);
        if (next == old) return;
        final mutation = ref.read(growthMutationProvider);
        final error = next.$2 > old.$2
            ? mutation.errorFor(GrowthOperation.review)
            : mutation.errorFor(GrowthOperation.wishlist);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(error ?? StateError('Action failed'))),
          ),
        );
      },
    );

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous?.isLoggedIn != true && next.isLoggedIn) {
        unawaited(_recordViewIfAuthenticated());
      }
    });
    ref.listen(marketplaceShareControllerProvider, (previous, next) {
      if (!next.hasError || previous?.error == next.error) return;
      final message = next.error.toString().replaceFirst('Bad state: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    });

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(tr(ref, 'Product Detail', 'รายละเอียดสินค้า')),
        actions: [
          IconButton(
            tooltip: 'Share product',
            onPressed: item == null || shareState.isLoading
                ? null
                : () => ref.read(marketplaceShareControllerProvider.notifier).shareProduct(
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
                ? tr(ref, 'Remove from wishlist', 'ลบออกจากรายการโปรด')
                : tr(ref, 'Add to wishlist', 'เพิ่มในรายการโปรด'),
            onPressed: !loggedIn
                ? _goToLogin
                : wishlist?.value == null
                    ? null
                    : () => ref.read(growthMutationProvider.notifier).toggleWishlist(
                          widget.id,
                          wishlisted: wishlist!.value!,
                        ),
            icon: Icon(
              wishlist?.value == true ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            ),
          ),
        ],
      ),
      bottomNavigationBar: item == null
          ? null
          : _PurchaseBar(
              enabled: canPurchase,
              needsSelection: requiresVariant && selectedVariant == null,
              onAdd: () => _addToCart(selectedVariant),
              onBuy: () => _buyNow(selectedVariant),
            ),
      body: ResponsiveCenter(
        child: product.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(productDetailProvider(widget.id)),
          ),
          data: (item) => _buildProduct(item),
        ),
      ),
    );
  }

  Widget _buildProduct(ProductModel item) {
    final images = item.images.isEmpty ? [item.mainImage] : item.images;
    final selectedVariant = _selectedVariant(item);
    final displayPrice = selectedVariant?.price ?? item.price;
    final displayStock = selectedVariant?.stock ?? item.stock;
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final imageWidth = wide ? constraints.maxWidth * .48 : constraints.maxWidth;
        final detailsWidth = wide ? constraints.maxWidth * .52 : constraints.maxWidth;
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Flex(
              direction: wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: imageWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(26),
                          child: AspectRatio(
                            aspectRatio: 4 / 3,
                            child: PageView.builder(
                              itemCount: images.length,
                              onPageChanged: (value) => setState(() => imagePage = value),
                              itemBuilder: (_, index) =>
                                  AppProductImage(image: images[index], semanticLabel: item.name),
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
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${imagePage + 1}/${images.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: detailsWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          money.format(displayPrice),
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _MetaChip(
                              icon: Icons.storefront_outlined,
                              label: item.sellerName,
                              onTap: () => SellerProfileRoute(seller: item.sellerId).push<void>(
                                context,
                              ),
                            ),
                            _MetaChip(
                              icon: Icons.inventory_2_outlined,
                              label: '${tr(ref, 'Stock', 'คงเหลือ')} $displayStock',
                            ),
                            _MetaChip(
                              icon: Icons.category_outlined,
                              label: categoryLabel(ref, item.category),
                              highlighted: true,
                            ),
                            if (item.ratingCount > 0)
                              _MetaChip(
                                icon: Icons.star_rounded,
                                label:
                                    '${item.ratingAverage.toStringAsFixed(1)} (${item.ratingCount})',
                                highlighted: true,
                              ),
                            _MetaChip(
                              icon: Icons.favorite_outline_rounded,
                              label: '${item.wishlistCount} saved',
                            ),
                            _MetaChip(
                              icon: Icons.visibility_outlined,
                              label: '${item.uniqueViewCount} views',
                            ),
                          ],
                        ),
                        if (item.variants.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          Text(
                            tr(ref, 'Choose an option', 'เลือกตัวเลือกสินค้า'),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final option in item.variants)
                                ChoiceChip(
                                  label: Text(
                                    '${option.name} • ${money.format(option.price)}',
                                  ),
                                  selected: selectedVariantId == option.id,
                                  onSelected: option.isAvailable
                                      ? (_) => setState(() {
                                            selectedVariantId = option.id;
                                            quantity = 1;
                                          })
                                      : null,
                                ),
                            ],
                          ),
                          if (selectedVariantId == null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                tr(
                                  ref,
                                  'Select an available option before purchasing.',
                                  'เลือกตัวเลือกที่พร้อมจำหน่ายก่อนสั่งซื้อ',
                                ),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: 18),
                        ProductQuantityStepper(
                          value: quantity,
                          canDecrease: quantity > 1,
                          canIncrease: quantity < displayStock && quantity < 99,
                          onDecrease: () => setState(() => quantity--),
                          onIncrease: () => setState(() => quantity++),
                        ),
                        const SizedBox(height: 18),
                        ProductSellerCard(
                          productId: item.id,
                          sellerKey: item.sellerId,
                        ),
                        const SizedBox(height: 18),
                        AppInfoPanel(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr(ref, 'Description', 'รายละเอียด'),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                item.description.trim().isEmpty
                                    ? tr(
                                        ref,
                                        'No product description has been added yet.',
                                        'ยังไม่มีรายละเอียดสินค้า',
                                      )
                                    : item.description.trim(),
                                style: const TextStyle(height: 1.55),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        ProductReviewsSection(
                          productId: item.id,
                          onWriteReview: () => _writeReview(item.id),
                        ),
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

  ProductVariantModel? _selectedVariant(ProductModel? product) {
    if (product == null || selectedVariantId == null) return null;
    for (final variant in product.variants) {
      if (variant.id == selectedVariantId) return variant;
    }
    return null;
  }

  Future<void> _addToCart(ProductVariantModel? variant) async {
    if (!_isAuthenticated()) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(cartProvider.notifier).add(
            widget.id,
            quantity,
            variantId: variant?.id,
          );
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(tr(ref, 'Added to cart', 'เพิ่มลงตะกร้าแล้ว'))),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(friendlyError(error))),
      );
    }
  }

  void _buyNow(ProductVariantModel? variant) {
    if (!_isAuthenticated()) return;
    final uri = Uri(
      path: '/checkout',
      queryParameters: {
        'productId': widget.id,
        'quantity': '$quantity',
        if (variant != null) 'variantId': variant.id,
      },
    );
    unawaited(context.push(uri.toString()));
  }

  Future<void> _writeReview(String productId) async {
    if (!_isAuthenticated()) return;
    final draft = await showDialog<_ReviewDraft>(
      context: context,
      routeSettings: const RouteSettings(name: 'write-product-review'),
      builder: (_) => const _ReviewDialog(),
    );
    if (draft == null) return;
    await ref.read(growthMutationProvider.notifier).submitReview(
          productId,
          draft.rating,
          draft.title,
          draft.body,
        );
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
    context.go(Uri(path: '/login', queryParameters: {'next': next}).toString());
  }
}

class _PurchaseBar extends ConsumerWidget {
  const _PurchaseBar({
    required this.enabled,
    required this.needsSelection,
    required this.onAdd,
    required this.onBuy,
  });

  final bool enabled;
  final bool needsSelection;
  final VoidCallback onAdd;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 22,
              offset: Offset(0, -8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (needsSelection)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  tr(
                    ref,
                    'Choose an option to continue',
                    'เลือกตัวเลือกสินค้าเพื่อดำเนินการต่อ',
                  ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: AppWidgetKeys.productAddToCartButton,
                    onPressed: enabled ? onAdd : null,
                    child: Text(tr(ref, 'Add to Cart', 'เพิ่มลงตะกร้า')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: enabled ? onBuy : null,
                    child: Text(tr(ref, 'Buy Now', 'ซื้อทันที')),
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
  const ProductSellerCard({
    super.key,
    required this.productId,
    required this.sellerKey,
  });

  final String productId;
  final String sellerKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = productSellerSummaryProvider(sellerKey);
    final summary = ref.watch(provider);
    final data = summary.value;
    final loggedIn = ref.watch(
      authProvider.select((state) => state.isLoggedIn),
    );

    ref.listen(
      provider.select((value) => value.value?.actionErrorSerial ?? 0),
      (previous, next) {
        if (next <= (previous ?? 0)) return;
        final error = ref.read(provider).value?.actionError;
        if (error == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyError(error))),
        );
      },
    );

    if (summary.hasError && data == null) {
      return AppInfoPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Seller information is unavailable',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            const Text('Open the shop directly or retry this summary.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(provider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _viewShop(context),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('View shop'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (data == null) {
      return const AppInfoPanel(
        padding: EdgeInsets.all(18),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 14),
            Expanded(child: Text('Loading seller profile...')),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: profile.logoUrl == null
                    ? Center(
                        child: Text(
                          profile.shopName.isEmpty
                              ? 'S'
                              : profile.shopName.characters.first.toUpperCase(),
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: colors.onPrimaryContainer,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                      )
                    : AppProductImage(
                        image: profile.logoUrl!,
                        semanticLabel: '${profile.shopName} logo',
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.shopName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        if (profile.verified) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.verified_rounded,
                            color: colors.primary,
                            size: 20,
                          ),
                        ],
                      ],
                    ),
                    if (profile.location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        profile.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      '${NumberFormat.compact().format(profile.followerCount)} followers  •  '
                      '${NumberFormat.compact().format(profile.productCount)} products',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              profile.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (data.followStatus?.rewardCouponCode.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              'Follower reward: ${data.followStatus!.rewardCouponCode}',
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _viewShop(context),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('View shop'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: data.followInProgress
                      ? null
                      : () => _follow(context, ref, provider, loggedIn),
                  icon: data.followInProgress
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          following ? Icons.check_rounded : Icons.add_rounded,
                        ),
                  label: Text(following ? 'Following' : 'Follow'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _viewShop(BuildContext context) {
    unawaited(SellerProfileRoute(seller: sellerKey).push<void>(context));
  }

  void _follow(
    BuildContext context,
    WidgetRef ref,
    ProductSellerSummaryProvider provider,
    bool loggedIn,
  ) {
    if (!loggedIn) {
      final next = ProductDetailRoute(id: productId).location;
      context.go(
        Uri(path: '/login', queryParameters: {'next': next}).toString(),
      );
      return;
    }
    unawaited(ref.read(provider.notifier).toggleFollow());
  }
}

class ProductReviewsSection extends ConsumerWidget {
  const ProductReviewsSection({
    super.key,
    required this.productId,
    required this.onWriteReview,
  });

  final String productId;
  final VoidCallback onWriteReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewsProvider(productId));
    final loggedIn = ref.watch(
      authProvider.select((state) => state.isLoggedIn),
    );
    final eligibility = loggedIn ? ref.watch(reviewEligibilityProvider(productId)) : null;
    return AppInfoPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(ref, 'Verified reviews', 'รีวิวจากผู้ซื้อจริง'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _reviewAction(context, ref, loggedIn, eligibility),
              icon: Icon(_reviewActionIcon(loggedIn, eligibility)),
              label: Text(_reviewActionLabel(loggedIn, eligibility)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _reviewAccessMessage(loggedIn, eligibility),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          reviews.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorState(
              message: friendlyError(error),
              onRetry: () => ref.invalidate(reviewsProvider(productId)),
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return Text(tr(ref, 'No reviews yet.', 'ยังไม่มีรีวิว'));
              }
              return Column(
                children: [
                  for (final review in page.items.take(5)) _ReviewTile(review: review),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  VoidCallback? _reviewAction(
    BuildContext context,
    WidgetRef ref,
    bool loggedIn,
    AsyncValue<ReviewEligibilityModel>? eligibility,
  ) {
    if (!loggedIn) {
      return () {
        final next = ProductDetailRoute(id: productId).location;
        context.go(
          Uri(path: '/login', queryParameters: {'next': next}).toString(),
        );
      };
    }
    if (eligibility == null || eligibility.isLoading) return null;
    if (eligibility.hasError) {
      return () => ref.invalidate(reviewEligibilityProvider(productId));
    }
    return eligibility.value?.eligible == true ? onWriteReview : null;
  }

  IconData _reviewActionIcon(
    bool loggedIn,
    AsyncValue<ReviewEligibilityModel>? eligibility,
  ) {
    if (!loggedIn) return Icons.login_rounded;
    if (eligibility?.hasError == true) return Icons.refresh_rounded;
    if (eligibility?.value?.eligible != true) {
      return Icons.lock_outline_rounded;
    }
    return Icons.rate_review_outlined;
  }

  String _reviewActionLabel(
    bool loggedIn,
    AsyncValue<ReviewEligibilityModel>? eligibility,
  ) {
    if (!loggedIn) return 'Sign in to review';
    if (eligibility == null || eligibility.isLoading) {
      return 'Checking purchase';
    }
    if (eligibility.hasError) return 'Check again';
    if (eligibility.value?.eligible != true) {
      return 'Delivered orders only';
    }
    return 'Write review';
  }

  String _reviewAccessMessage(
    bool loggedIn,
    AsyncValue<ReviewEligibilityModel>? eligibility,
  ) {
    if (!loggedIn) {
      return 'Sign in and we will verify that this product was delivered to you.';
    }
    if (eligibility == null || eligibility.isLoading) {
      return 'Checking your delivered orders before enabling reviews.';
    }
    if (eligibility.hasError) {
      return 'Review access could not be verified. The form stays locked until the check succeeds.';
    }
    if (eligibility.value?.eligible == true) {
      return 'Your delivered purchase is verified.';
    }
    return 'You can review this product after an order containing it is marked delivered.';
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.customerName,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              if (review.verifiedPurchase)
                const Chip(
                  avatar: Icon(Icons.verified_rounded, size: 16),
                  label: Text('Verified'),
                ),
            ],
          ),
          Row(
            children: List.generate(
              5,
              (index) => Icon(
                index < review.rating ? Icons.star_rounded : Icons.star_border_rounded,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          if (review.title.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              review.title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
          if (review.body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(review.body),
          ],
          const Divider(height: 24),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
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
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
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
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: chip,
        ),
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
      mainAxisSize: MainAxisSize.min,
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
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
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

class _ReviewDraft {
  const _ReviewDraft(this.rating, this.title, this.body);

  final int rating;
  final String title;
  final String body;
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog();

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final body = TextEditingController();
  int rating = 5;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Write a review'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: rating,
                  decoration: const InputDecoration(labelText: 'Rating'),
                  items: [
                    for (var value = 5; value >= 1; value--)
                      DropdownMenuItem(
                        value: value,
                        child: Text('$value stars'),
                      ),
                  ],
                  onChanged: (value) => setState(() => rating = value ?? 5),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: title,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 3 ? 'Use at least 3 characters.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: body,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  decoration: const InputDecoration(labelText: 'Review'),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 10 ? 'Use at least 10 characters.' : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(
              context,
              _ReviewDraft(rating, title.text.trim(), body.text.trim()),
            );
          },
          child: const Text('Submit'),
        ),
      ],
    );
  }
}
