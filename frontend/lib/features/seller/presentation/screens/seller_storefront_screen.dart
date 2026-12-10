import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class SellerStorefrontScreen extends ConsumerWidget {
  const SellerStorefrontScreen({super.key, required this.sellerKey});

  final String sellerKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = sellerStorefrontProvider(sellerKey);
    final storefront = ref.watch(provider);
    final shareState = ref.watch(marketplaceShareControllerProvider);
    final data = storefront.value;

    ref.listen(marketplaceShareControllerProvider, (previous, next) {
      if (!next.hasError || previous?.error == next.error) return;
      ref.read(appMessengerProvider).show(context, friendlyError(next.error!));
    });
    ref.listen(
      provider.select((value) => value.value?.actionErrorSerial ?? 0),
      (previous, next) {
        if (next <= (previous ?? 0)) return;
        final error = ref.read(provider).value?.actionError;
        if (error == null) return;
        ref.read(appMessengerProvider).show(context, friendlyError(error));
      },
    );

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(data?.profile.shopName ?? 'Seller store'),
        actions: [
          IconButton(
            tooltip: 'Share seller',
            onPressed: data == null || shareState.isLoading
                ? null
                : () => ref.read(marketplaceShareControllerProvider.notifier).shareSeller(
                      sellerKey:
                          data.profile.slug.isEmpty ? data.profile.sellerId : data.profile.slug,
                      shopName: data.profile.shopName,
                      origin: shareOriginForContext(context),
                    ),
            icon: shareState.isLoading
                ? const SizedBox.square(
                    dimension: AppIconSize.md,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.ios_share_rounded),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: storefront.when(
          loading: () => data == null
              ? const SellerStorefrontLoading()
              : SellerStorefrontContent(
                  sellerKey: sellerKey,
                  productsLoading: true,
                  onFollow: () => _follow(context, ref),
                  onNotifications: () => ref.read(provider.notifier).toggleNotifications(),
                  onProductTap: (id) => ProductDetailRoute(id: id).push<void>(context),
                  onSearch: ref.read(provider.notifier).setSearch,
                  onCategory: ref.read(provider.notifier).setCategory,
                  onSort: ref.read(provider.notifier).setSort,
                  onPage: ref.read(provider.notifier).setPage,
                ),
          error: (error, stackTrace) => AppErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(provider),
          ),
          data: (value) => SellerStorefrontContent(
            sellerKey: sellerKey,
            productsLoading: value.productsLoading,
            onFollow: () => _follow(context, ref),
            onNotifications: () => ref.read(provider.notifier).toggleNotifications(),
            onProductTap: (id) => ProductDetailRoute(id: id).push<void>(context),
            onSearch: ref.read(provider.notifier).setSearch,
            onCategory: ref.read(provider.notifier).setCategory,
            onSort: ref.read(provider.notifier).setSort,
            onPage: ref.read(provider.notifier).setPage,
          ),
        ),
      ),
    );
  }

  void _follow(BuildContext context, WidgetRef ref) {
    if (!ref.read(authProvider).isLoggedIn) {
      final next = SellerProfileRoute(seller: sellerKey).location;
      LoginRoute(next: next).go(context);
      return;
    }
    unawaited(
      ref.read(sellerStorefrontProvider(sellerKey).notifier).toggleFollow(),
    );
  }
}

/// The shop page body. Watches the storefront of [sellerKey]; every section
/// below it takes plain values or watches the same provider.
class SellerStorefrontContent extends ConsumerWidget {
  const SellerStorefrontContent({
    super.key,
    required this.sellerKey,
    required this.productsLoading,
    required this.onFollow,
    required this.onNotifications,
    required this.onProductTap,
    required this.onSearch,
    required this.onCategory,
    required this.onSort,
    required this.onPage,
  });

  final String sellerKey;
  final bool productsLoading;
  final VoidCallback onFollow;
  final VoidCallback onNotifications;
  final ValueChanged<String> onProductTap;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onCategory;
  final ValueChanged<String> onSort;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(sellerStorefrontProvider(sellerKey)).value;
    if (data == null) return const SellerStorefrontLoading();
    final products = data.products;
    final money = NumberFormat.currency(locale: 'th_TH', symbol: '฿');
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SellerProfileHeader(
            sellerKey: sellerKey,
            onFollow: onFollow,
            onNotifications: onNotifications,
          ),
        ),
        if (data.vouchers.isNotEmpty)
          SliverToBoxAdapter(
            child: SellerVoucherSection(
              vouchers: [
                for (final voucher in data.vouchers)
                  ShopVoucherCard(
                    discount: voucher.discountType == 'percent'
                        ? '${voucher.discountValue}% off'
                        : '${money.format(voucher.discountValue / 100)} off',
                    description: voucher.description,
                    code: voucher.code,
                  ),
              ],
            ),
          ),
        if (data.bestsellers?.items.isNotEmpty == true)
          SliverToBoxAdapter(
            child: SellerProductRail(
              title: 'Bestsellers',
              icon: Icons.local_fire_department_rounded,
              products: [
                for (final product in data.bestsellers!.items)
                  ProductCard(
                    key: AppWidgetKeys.storefrontProduct('Bestsellers', product.id),
                    productId: product.id,
                    name: product.name,
                    image: product.mainImage,
                    category: product.category,
                    price: product.price,
                    salePrice: product.flashSale?.salePrice,
                    saleDiscountPercent: product.flashSale?.discountPercent,
                    sellerName: product.sellerName,
                    onTap: () => onProductTap(product.id),
                  ),
              ],
            ),
          ),
        if (data.newest?.items.isNotEmpty == true)
          SliverToBoxAdapter(
            child: SellerProductRail(
              title: 'New arrivals',
              icon: Icons.auto_awesome_rounded,
              products: [
                for (final product in data.newest!.items)
                  ProductCard(
                    key: AppWidgetKeys.storefrontProduct('New arrivals', product.id),
                    productId: product.id,
                    name: product.name,
                    image: product.mainImage,
                    category: product.category,
                    price: product.price,
                    salePrice: product.flashSale?.salePrice,
                    saleDiscountPercent: product.flashSale?.discountPercent,
                    sellerName: product.sellerName,
                    onTap: () => onProductTap(product.id),
                  ),
              ],
            ),
          ),
        SliverToBoxAdapter(
          child: SellerCatalogToolbar(
            total: products.meta.total,
            category: data.category,
            sort: data.sort,
            categories: data.profile.categories,
            onSearch: onSearch,
            onCategory: onCategory,
            onSort: onSort,
          ),
        ),
        if (productsLoading) const SliverToBoxAdapter(child: LinearProgressIndicator()),
        if (products.items.isEmpty)
          const SliverToBoxAdapter(
            child: SizedBox(
              height: 280,
              child: AppEmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'No matching products',
                message: 'Try another search, category, or sort.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.lg,
              AppSpace.sm,
              AppSpace.lg,
              AppSpace.lg,
            ),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                crossAxisSpacing: AppSpace.md,
                mainAxisSpacing: AppSpace.md,
                childAspectRatio: .67,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final product = products.items[index];
                  return ProductCard(
                    key: ValueKey(product.id),
                    heroImage: true,
                    productId: product.id,
                    name: product.name,
                    image: product.mainImage,
                    category: product.category,
                    price: product.price,
                    salePrice: product.flashSale?.salePrice,
                    saleDiscountPercent: product.flashSale?.discountPercent,
                    sellerName: product.sellerName,
                    onTap: () => onProductTap(product.id),
                  );
                },
                childCount: products.items.length,
              ),
            ),
          ),
        if (products.meta.totalPages > 1)
          SliverToBoxAdapter(
            child: SellerCatalogPagination(
              page: products.meta.page,
              totalPages: products.meta.totalPages,
              onPage: onPage,
            ),
          ),
        if (data.profile.shippingPolicy.isNotEmpty || data.profile.returnPolicy.isNotEmpty)
          SliverToBoxAdapter(
            child: SellerPolicies(
              shippingPolicy: data.profile.shippingPolicy,
              returnPolicy: data.profile.returnPolicy,
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xxl)),
      ],
    );
  }
}

class SellerCatalogToolbar extends StatelessWidget {
  const SellerCatalogToolbar({
    super.key,
    required this.total,
    required this.category,
    required this.sort,
    required this.categories,
    required this.onSearch,
    required this.onCategory,
    required this.onSort,
  });

  /// Products matching the current filters.
  final int total;

  /// Selected category; empty for all.
  final String category;
  final String sort;
  final List<String> categories;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onCategory;
  final ValueChanged<String> onSort;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.xl,
        AppSpace.lg,
        AppSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'All products',
                  style:
                      Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              Text('$total items'),
            ],
          ),
          AppSpace.gapMd,
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Search this shop',
            ),
            onChanged: onSearch,
          ),
          AppSpace.gapMd,
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: category.isEmpty,
                onSelected: (_) => onCategory(''),
              ),
              for (final option in categories)
                ChoiceChip(
                  label: Text(option),
                  selected: category == option,
                  onSelected: (_) => onCategory(option),
                ),
              DropdownButton<String>(
                value: sort,
                onChanged: (value) {
                  if (value != null) onSort(value);
                },
                items: [
                  DropdownMenuItem(value: 'newest', child: Text(context.l10n.sortNewest)),
                  DropdownMenuItem(
                    value: 'bestseller',
                    child: Text(context.l10n.sortBestselling),
                  ),
                  DropdownMenuItem(value: 'rating', child: Text(context.l10n.sortTopRated)),
                  const DropdownMenuItem(
                    value: 'price_asc',
                    child: Text('Price: low to high'),
                  ),
                  const DropdownMenuItem(
                    value: 'price_desc',
                    child: Text('Price: high to low'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SellerProductRail extends StatelessWidget {
  const SellerProductRail({
    super.key,
    required this.title,
    required this.icon,
    required this.products,
  });

  final String title;
  final IconData icon;

  /// One product card per rail entry.
  final List<Widget> products;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                AppSpace.gapSm,
                Text(
                  title,
                  style:
                      Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          AppSpace.gapMd,
          SizedBox(
            height: 310,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              scrollDirection: Axis.horizontal,
              itemCount: products.length,
              separatorBuilder: (_, _) => AppSpace.gapMd,
              itemBuilder: (context, index) => SizedBox(width: 180, child: products[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class SellerVoucherSection extends StatelessWidget {
  const SellerVoucherSection({super.key, required this.vouchers});

  /// One [ShopVoucherCard] per voucher.
  final List<Widget> vouchers;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Text(
              'Shop vouchers',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          AppSpace.gapMd,
          SizedBox(
            height: 132,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              scrollDirection: Axis.horizontal,
              itemCount: vouchers.length,
              separatorBuilder: (_, _) => AppSpace.gapMd,
              itemBuilder: (context, index) => SizedBox(width: 270, child: vouchers[index]),
            ),
          ),
        ],
      ),
    );
  }
}

/// A shop voucher: what it takes off, its description and its code.
class ShopVoucherCard extends StatelessWidget {
  const ShopVoucherCard({
    super.key,
    required this.discount,
    required this.description,
    required this.code,
  });

  final String discount;
  final String description;
  final String code;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              discount,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            Text(description, maxLines: 1, overflow: TextOverflow.ellipsis),
            const Spacer(),
            SelectableText(code, style: const TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

class SellerProfileHeader extends ConsumerWidget {
  const SellerProfileHeader({
    super.key,
    required this.sellerKey,
    required this.onFollow,
    required this.onNotifications,
  });

  final String sellerKey;
  final VoidCallback onFollow;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(sellerStorefrontProvider(sellerKey)).value;
    if (data == null) return const SizedBox.shrink();
    final profile = data.profile;
    final colors = Theme.of(context).colorScheme;
    final following = data.followStatus?.following == true;
    return Column(
      children: [
        SizedBox(
          height: 190,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (profile.bannerUrl != null)
                AppProductImage(
                  image: profile.bannerUrl!,
                  semanticLabel: '${profile.shopName} banner',
                )
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colors.primaryContainer,
                        colors.secondaryContainer,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: .58),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ],
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -42),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: AppInfoPanel(
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SellerLogo(logoUrl: profile.logoUrl, shopName: profile.shopName),
                      AppSpace.gapLg,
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
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                ),
                                if (profile.verified) ...[
                                  AppSpace.gapSm,
                                  Icon(
                                    Icons.verified_rounded,
                                    color: colors.primary,
                                    size: AppIconSize.md,
                                  ),
                                ],
                              ],
                            ),
                            if (profile.location.isNotEmpty)
                              Text(
                                profile.location,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: colors.onSurfaceVariant),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  AppSpace.gapLg,
                  // Actions get their own row so the shop name keeps the full
                  // width beside the logo, as in the product seller card.
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: data.followInProgress ? null : onFollow,
                          icon: data.followInProgress
                              ? const SizedBox.square(
                                  dimension: AppIconSize.sm,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  following ? Icons.check_rounded : Icons.add_rounded,
                                ),
                          label: Text(following ? 'Following' : 'Follow'),
                        ),
                      ),
                      if (following) ...[
                        AppSpace.gapSm,
                        IconButton(
                          tooltip: data.followStatus!.notificationsEnabled
                              ? 'Disable shop alerts'
                              : 'Enable shop alerts',
                          onPressed: data.notificationInProgress ? null : onNotifications,
                          icon: Icon(
                            data.followStatus!.notificationsEnabled
                                ? Icons.notifications_active_rounded
                                : Icons.notifications_off_outlined,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (profile.description.isNotEmpty) ...[
                    AppSpace.gapLg,
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(profile.description),
                    ),
                  ],
                  AppSpace.gapLg,
                  Divider(color: colors.outlineVariant),
                  AppSpace.gapMd,
                  Wrap(
                    spacing: AppSpace.xl,
                    runSpacing: AppSpace.md,
                    alignment: WrapAlignment.center,
                    children: [
                      SellerStat(
                        label: 'Rating',
                        value: profile.metrics.ratingCount == 0
                            ? 'New'
                            : profile.metrics.ratingAverage.toStringAsFixed(1),
                      ),
                      SellerStat(
                        label: 'Sold',
                        value: NumberFormat.compact().format(profile.metrics.unitsSold),
                      ),
                      SellerStat(
                        label: 'Response',
                        value: '${profile.metrics.responseRate.toStringAsFixed(0)}%',
                      ),
                      SellerStat(
                        label: 'On-time ship',
                        value: '${profile.metrics.onTimeShippingRate.toStringAsFixed(0)}%',
                      ),
                      SellerStat(
                        label: 'Avg ship',
                        value: profile.metrics.averageShipHours == 0
                            ? 'New'
                            : '${profile.metrics.averageShipHours.toStringAsFixed(0)}h',
                      ),
                      SellerStat(
                        label: 'Followers',
                        value: NumberFormat.compact().format(profile.followerCount),
                      ),
                      SellerStat(
                        label: 'Products',
                        value: NumberFormat.compact().format(profile.productCount),
                      ),
                    ],
                  ),
                  if (data.followStatus?.rewardCouponCode.isNotEmpty == true) ...[
                    AppSpace.gapMd,
                    Text(
                      'Follower reward: ${data.followStatus!.rewardCouponCode}',
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SellerLogo extends StatelessWidget {
  const SellerLogo({super.key, required this.logoUrl, required this.shopName});

  final String? logoUrl;
  final String shopName;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 76,
      height: 76,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: AppRadius.brLg,
        border: Border.all(color: colors.surface, width: 3),
      ),
      child: logoUrl != null
          ? AppProductImage(
              image: logoUrl!,
              semanticLabel: '$shopName logo',
            )
          : Center(
              child: Text(
                shopName.isEmpty ? 'S' : shopName.characters.first.toUpperCase(),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ),
    );
  }
}

class SellerStat extends StatelessWidget {
  const SellerStat({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      child: Column(
        children: [
          AppGradientText(
            value,
            maxLines: 1,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          AppSpace.gapXs,
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class SellerPolicies extends StatelessWidget {
  const SellerPolicies({super.key, required this.shippingPolicy, required this.returnPolicy});

  final String shippingPolicy;
  final String returnPolicy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
      child: Card(
        child: ExpansionTile(
          leading: const Icon(Icons.policy_outlined),
          title: Text(context.l10n.shopPolicies),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            0,
            AppSpace.lg,
            AppSpace.lg,
          ),
          children: [
            if (shippingPolicy.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(context.l10n.shippingLabel),
                subtitle: Text(shippingPolicy),
              ),
            if (returnPolicy.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.assignment_return_outlined),
                title: Text(context.l10n.returnsPolicy),
                subtitle: Text(returnPolicy),
              ),
          ],
        ),
      ),
    );
  }
}

class SellerCatalogPagination extends StatelessWidget {
  const SellerCatalogPagination({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPage,
  });

  final int page;
  final int totalPages;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Previous page',
            onPressed: page > 1 ? () => onPage(page - 1) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text('Page $page of $totalPages'),
          IconButton(
            tooltip: 'Next page',
            onPressed: page < totalPages ? () => onPage(page + 1) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class SellerStorefrontLoading extends StatelessWidget {
  const SellerStorefrontLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}
