import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  static const categories = [
    'All',
    'Electronics',
    'Fashion',
    'Food',
    'Sports',
    'Beauty',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final products = ref.watch(productsProvider);
    final selected = ref.watch(categoryProvider);
    final notifications = ref.watch(notificationsProvider);
    final wide = context.isExpanded;
    final visuals = context.visuals;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      key: AppWidgetKeys.homeScreen,
      appBar: AppBar(
        backgroundColor: colors.primary,
        foregroundColor: visuals.onBrand,
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        flexibleSpace: const AppBrandSurface(
          borderRadius: BorderRadius.zero,
          child: SizedBox.expand(),
        ),
        titleTextStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: visuals.onBrand,
              fontWeight: FontWeight.w900,
            ),
        title: Text(context.l10n.appTitle),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: context.l10n.notifications,
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => const NotificationsRoute().push<void>(context),
              ),
              if ((notifications.value?.unreadCount ?? 0) > 0)
                Positioned(
                  right: 5,
                  top: 5,
                  child: CircleAvatar(
                    radius: 9,
                    backgroundColor: visuals.onBrand,
                    child: Text(
                      '${notifications.value!.unreadCount.clamp(0, 99)}',
                      style: TextStyle(
                        color: colors.primary,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            key: AppWidgetKeys.homeProfileButton,
            tooltip: context.l10n.profile,
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => const ProfileRoute().push<void>(context),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                key: AppWidgetKeys.homeCartButton,
                tooltip: context.l10n.cart,
                icon: const Icon(Icons.shopping_bag_outlined),
                onPressed: () => const CartRoute().push<void>(context),
              ),
              Positioned(
                right: 6,
                top: 6,
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: visuals.onBrand,
                  child: Text(
                    '${cart.value?.count ?? 0}',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      // Adaptive navigation: a permanent side drawer on expanded windows
      // (tablet / desktop / wide split-view pane), a hamburger drawer on
      // compact and medium — driven purely by the window (pane) width.
      drawer: wide ? null : const ShopDrawer(),
      body: Row(
        children: [
          if (wide) const ShopDrawer(),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: context.contentMaxWidth),
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(productsProvider);
                  },
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                          child: AppHeroPanel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppGradientText(
                                  context.l10n.discoverProducts,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  context.l10n.curatedPicksFromTrustedSellers,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(Icons.search_rounded),
                                    hintText: context.l10n.searchProducts,
                                    filled: true,
                                  ),
                                  textInputAction: TextInputAction.search,
                                  onSubmitted: (value) {
                                    ref.read(searchProvider.notifier).set(value.trim());
                                    ref.read(productPageProvider.notifier).set(1);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Container(
                          height: 52,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            scrollDirection: Axis.horizontal,
                            itemCount: categories.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 10),
                            itemBuilder: (_, i) => ChoiceChip(
                              label: Text(categoryLabel(context, categories[i])),
                              selected: selected == categories[i],
                              showCheckmark: false,
                              avatar: selected == categories[i]
                                  ? const Icon(Icons.check_rounded, size: 16)
                                  : null,
                              onSelected: (_) {
                                ref.read(categoryProvider.notifier).set(categories[i]);
                                ref.read(productPageProvider.notifier).set(1);
                              },
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: CatalogToolbar()),
                      const SliverToBoxAdapter(child: RecentlyViewedSection()),
                      products.when(
                        data: (page) {
                          final items = page.items;
                          if (items.isEmpty) {
                            return SliverFillRemaining(
                              child: AppEmptyState(
                                icon: Icons.inventory_2_outlined,
                                title: context.l10n.noProductsYet,
                                message: context.l10n.productsWillAppearHereAfterSellers,
                                action: OutlinedButton.icon(
                                  onPressed: () => ref.invalidate(productsProvider),
                                  icon: const Icon(Icons.refresh),
                                  label: Text(context.l10n.refresh),
                                ),
                              ),
                            );
                          }
                          return SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            sliver: SliverGrid(
                              // Columns derived from the available width, so the grid
                              // reflows: ~1-2 in a narrow split-view pane, 4+ on a tablet
                              // or wide window — no device/orientation checks needed.
                              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 200,
                                mainAxisExtent:
                                    340 + 120 * (MediaQuery.textScalerOf(context).scale(1) - 1),
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (_, i) => ProductCard(
                                  productId: items[i].id,
                                  name: items[i].name,
                                  image: items[i].mainImage,
                                  category: items[i].category,
                                  price: items[i].price,
                                  sellerName: items[i].sellerName,
                                  onTap: () => ProductDetailRoute(
                                    id: items[i].id,
                                  ).push<void>(context),
                                  onSellerTap: () => SellerProfileRoute(
                                    seller: items[i].sellerId,
                                  ).push<void>(context),
                                ),
                                childCount: items.length,
                              ),
                            ),
                          );
                        },
                        loading: () => const SliverFillRemaining(
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (e, _) => SliverFillRemaining(
                          child: AppErrorState(
                            message: friendlyError(e),
                            onRetry: () => ref.invalidate(productsProvider),
                          ),
                        ),
                      ),
                      products.maybeWhen(
                        data: (page) => page.items.isEmpty
                            ? const SliverToBoxAdapter(child: SizedBox.shrink())
                            : SliverToBoxAdapter(
                                child: CatalogPagination(
                                  page: page.meta.page,
                                  totalPages: page.meta.totalPages,
                                  total: page.meta.total,
                                  hasPrevious: page.meta.hasPrevious,
                                  hasNext: page.meta.hasNext,
                                ),
                              ),
                        orElse: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShopDrawer extends ConsumerWidget {
  const ShopDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final settings = ref.watch(appSettingsProvider);
    final colors = Theme.of(context).colorScheme;
    return Drawer(
      width: 320,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 54, 20, 24),
            decoration: BoxDecoration(
              gradient: context.visuals.brandGradient,
              borderRadius: const BorderRadius.only(topRight: Radius.circular(28)),
              boxShadow: context.visuals.raisedShadow,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: colors.surface,
                  child: ClipOval(
                    child: user?.profileImage?.isNotEmpty == true
                        ? AppProductImage(
                            image: user!.profileImage!,
                            width: 68,
                            height: 68,
                          )
                        : Text(
                            user?.initials ?? 'U',
                            style: TextStyle(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? context.l10n.customer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.visuals.onBrand,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.visuals.onBrand.withValues(alpha: .86),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              children: [
                HomeDrawerTile(
                  icon: Icons.home_rounded,
                  label: context.l10n.home,
                  selected: true,
                  onTap: () => const HomeRoute().go(context),
                ),
                HomeDrawerTile(
                  icon: Icons.shopping_cart_rounded,
                  label: context.l10n.cart,
                  onTap: () => const CartRoute().push<void>(context),
                ),
                HomeDrawerTile(
                  icon: Icons.favorite_rounded,
                  label: context.l10n.wishlist,
                  onTap: () => const WishlistRoute().push<void>(context),
                ),
                HomeDrawerTile(
                  icon: Icons.storefront_rounded,
                  label: context.l10n.following,
                  onTap: () => const FollowingSellersRoute().push<void>(context),
                ),
                HomeDrawerTile(
                  icon: Icons.notifications_rounded,
                  label: context.l10n.notifications,
                  onTap: () => const NotificationsRoute().push<void>(context),
                ),
                HomeDrawerTile(
                  icon: Icons.receipt_long_rounded,
                  label: context.l10n.myOrders,
                  onTap: () => const OrdersRoute().push<void>(context),
                ),
                HomeDrawerTile(
                  icon: Icons.support_agent_rounded,
                  label: context.l10n.customerSupportMenu,
                  onTap: () => const SupportRoute().push<void>(context),
                ),
                HomeDrawerTile(
                  icon: Icons.currency_exchange_rounded,
                  label: context.l10n.refundRequestsMenu,
                  onTap: () => const RefundRequestsRoute().push<void>(context),
                ),
                HomeDrawerTile(
                  icon: Icons.person_rounded,
                  label: context.l10n.profile,
                  onTap: () => const ProfileRoute().push<void>(context),
                ),
                if (user?.isApprovedSeller ?? false)
                  HomeDrawerTile(
                    icon: Icons.storefront_rounded,
                    label: context.l10n.sellerDashboard,
                    onTap: () => const SellerDashboardRoute().push<void>(context),
                  ),
                if (user?.isAdmin ?? false)
                  HomeDrawerTile(
                    icon: Icons.admin_panel_settings_rounded,
                    label: context.l10n.adminDashboard,
                    onTap: () => const AdminRoute().push<void>(context),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
                  child: Text(
                    context.l10n.preferences,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                HomeSettingTile(
                  icon: settings.themeMode == ThemeMode.dark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  title: context.l10n.theme,
                  subtitle:
                      settings.themeMode == ThemeMode.dark ? context.l10n.dark : context.l10n.light,
                  onTap: () => ref.read(appSettingsProvider.notifier).toggleTheme(),
                ),
                HomeSettingTile(
                  icon: Icons.language_rounded,
                  title: context.l10n.language,
                  subtitle: settings.languageCode == 'en' ? 'English' : 'ไทย',
                  trailing: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HomeLanguagePill(
                          label: 'EN',
                          selected: settings.languageCode == 'en',
                        ),
                        HomeLanguagePill(
                          label: 'TH',
                          selected: settings.languageCode == 'th',
                        ),
                      ],
                    ),
                  ),
                  onTap: () => ref.read(appSettingsProvider.notifier).toggleLanguage(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
            child: HomeDrawerTile(
              icon: Icons.logout_rounded,
              label: context.l10n.logout,
              danger: true,
              onTap: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) {
                  const LoginRoute().go(context);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class CatalogToolbar extends ConsumerWidget {
  const CatalogToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(productSortProvider);
    final min = ref.watch(productMinPriceProvider);
    final max = ref.watch(productMaxPriceProvider);
    final pricePreset = switch ((min, max)) {
      (null, 1000.0) => 'under_1000',
      (1000.0, 5000.0) => '1000_5000',
      (5000.0, null) => 'over_5000',
      _ => 'all',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: sort,
              decoration: const InputDecoration(
                labelText: 'Sort',
                prefixIcon: Icon(Icons.sort_rounded),
              ),
              items: [
                DropdownMenuItem(
                  value: 'relevance',
                  child: Text(context.l10n.sortMostRelevant),
                ),
                DropdownMenuItem(value: 'newest', child: Text(context.l10n.sortNewest)),
                const DropdownMenuItem(
                  value: 'price_asc',
                  child: Text('Price: low to high'),
                ),
                const DropdownMenuItem(
                  value: 'price_desc',
                  child: Text('Price: high to low'),
                ),
                DropdownMenuItem(value: 'rating', child: Text(context.l10n.sortTopRated)),
                DropdownMenuItem(value: 'popular', child: Text(context.l10n.sortMostPopular)),
              ],
              onChanged: (value) {
                if (value == null) return;
                ref.read(productSortProvider.notifier).set(value);
                ref.read(productPageProvider.notifier).set(1);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: pricePreset,
              decoration: const InputDecoration(
                labelText: 'Price',
                prefixIcon: Icon(Icons.tune_rounded),
              ),
              items: [
                DropdownMenuItem(value: 'all', child: Text(context.l10n.anyPrice)),
                const DropdownMenuItem(
                  value: 'under_1000',
                  child: Text('Under ฿1,000'),
                ),
                const DropdownMenuItem(
                  value: '1000_5000',
                  child: Text('฿1,000–5,000'),
                ),
                const DropdownMenuItem(
                  value: 'over_5000',
                  child: Text('Over ฿5,000'),
                ),
              ],
              onChanged: (value) {
                final prices = switch (value) {
                  'under_1000' => (null, 1000.0),
                  '1000_5000' => (1000.0, 5000.0),
                  'over_5000' => (5000.0, null),
                  _ => (null, null),
                };
                ref.read(productMinPriceProvider.notifier).set(prices.$1);
                ref.read(productMaxPriceProvider.notifier).set(prices.$2);
                ref.read(productPageProvider.notifier).set(1);
              },
            ),
          ),
        ],
      ),
    );
  }
}

@visibleForTesting
class RecentlyViewedSection extends ConsumerWidget {
  const RecentlyViewedSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentlyViewedProvider);
    return recent.maybeWhen(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  context.l10n.recentlyViewed,
                  style:
                      Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 340 + 120 * (MediaQuery.textScalerOf(context).scale(1) - 1),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: items.take(10).length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => SizedBox(
                    width: 168,
                    child: ProductCard(
                      productId: items[index].id,
                      name: items[index].name,
                      image: items[index].mainImage,
                      category: items[index].category,
                      price: items[index].price,
                      sellerName: items[index].sellerName,
                      onTap: () => ProductDetailRoute(
                        id: items[index].id,
                      ).push<void>(context),
                      onSellerTap: () => SellerProfileRoute(
                        seller: items[index].sellerId,
                      ).push<void>(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

@visibleForTesting
class CatalogPagination extends ConsumerWidget {
  const CatalogPagination({
    super.key,
    required this.page,
    required this.totalPages,
    required this.total,
    required this.hasPrevious,
    required this.hasNext,
  });

  final int page;
  final int totalPages;
  final int total;
  final bool hasPrevious;
  final bool hasNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.filledTonal(
            tooltip: 'Previous page',
            onPressed:
                hasPrevious ? () => ref.read(productPageProvider.notifier).set(page - 1) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                'Page $page of $totalPages • $total products',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Next page',
            onPressed: hasNext ? () => ref.read(productPageProvider.notifier).set(page + 1) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

@visibleForTesting
class HomeDrawerTile extends StatelessWidget {
  const HomeDrawerTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = danger
        ? Theme.of(context).colorScheme.primary
        : selected
            ? colors.primary
            : colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: .12)
            : danger
                ? Theme.of(context).colorScheme.primary.withValues(alpha: .08)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            final scaffold = Scaffold.maybeOf(context);
            if (scaffold != null && scaffold.isDrawerOpen) {
              scaffold.closeDrawer();
            }
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: foreground),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@visibleForTesting
class HomeSettingTile extends StatelessWidget {
  const HomeSettingTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: colors.onSurfaceVariant),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@visibleForTesting
class HomeLanguagePill extends StatelessWidget {
  const HomeLanguagePill({super.key, required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: selected ? colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        boxShadow: selected
            ? const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Theme.of(context).colorScheme.primary : colors.onSurfaceVariant,
          fontWeight: FontWeight.w900,
          fontSize: 11,
        ),
      ),
    );
  }
}
