import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/flash_sale_widgets.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  static const categories = ['All', 'Electronics', 'Fashion', 'Food', 'Sports', 'Beauty'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider);
    final selected = ref.watch(categoryProvider);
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
        titleTextStyle: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: visuals.onBrand, fontWeight: FontWeight.w900),
        title: Text(context.l10n.appTitle),
      ),
      // Cart, notifications and account are tabs of the main shell (see
      // MainNavigationShell), which also owns the wide-window rail.
      body: Align(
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
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          // onSurfaceVariant measured 4.37-4.46:1 on the tinted
                          // hero panel, under WCAG's 4.5:1 for body text.
                          Text(
                            context.l10n.curatedPicksFromTrustedSellers,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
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
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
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
                const SliverToBoxAdapter(child: FlashSaleRail()),
                const SliverToBoxAdapter(child: RecentlyViewedSection()),
                products.when(
                  data: (page) {
                    final items = page.items;
                    final search = ref.watch(searchProvider);
                    if (items.isEmpty) {
                      return SliverFillRemaining(
                        child: AppEmptyState(
                          icon: search.isEmpty
                              ? Icons.inventory_2_outlined
                              : Icons.search_off_rounded,
                          title: search.isEmpty
                              ? context.l10n.noProductsYet
                              : context.l10n.searchNoResultsTitle,
                          message: search.isEmpty
                              ? context.l10n.productsWillAppearHereAfterSellers
                              : context.l10n.searchNoResultsBody(search),
                          action: OutlinedButton.icon(
                            onPressed: () => ref.invalidate(productsProvider),
                            icon: const Icon(Icons.refresh),
                            label: Text(context.l10n.refresh),
                          ),
                        ),
                      );
                    }
                    final grid = SliverPadding(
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
                            heroImage: true,
                            productId: items[i].id,
                            name: items[i].name,
                            image: items[i].mainImage,
                            category: items[i].category,
                            price: items[i].price,
                            salePrice: items[i].flashSale?.salePrice,
                            saleDiscountPercent: items[i].flashSale?.discountPercent,
                            sellerName: items[i].sellerName,
                            onTap: () => ProductDetailRoute(id: items[i].id).push<void>(context),
                            onSellerTap: () =>
                                SellerProfileRoute(seller: items[i].sellerId).push<void>(context),
                          ),
                          childCount: items.length,
                        ),
                      ),
                    );
                    final corrected = page.correctedQuery;
                    if (corrected == null) return grid;
                    return SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(child: SearchCorrectionNote(query: corrected)),
                        grid,
                      ],
                    );
                  },
                  loading: () => const SliverFillRemaining(child: AppSkeletonProductGrid()),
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
    );
  }
}

/// Says the results are for the server's spelling correction of a search
/// that found nothing as typed.
class SearchCorrectionNote extends StatelessWidget {
  const SearchCorrectionNote({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: AppWidgetKeys.searchCorrectionNote,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          Icon(Icons.spellcheck_rounded, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(context.l10n.searchShowingResultsFor(query))),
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
              decoration: InputDecoration(
                labelText: context.l10n.sortLabel,
                prefixIcon: const Icon(Icons.sort_rounded),
              ),
              items: [
                DropdownMenuItem(value: 'relevance', child: Text(context.l10n.sortMostRelevant)),
                DropdownMenuItem(value: 'newest', child: Text(context.l10n.sortNewest)),
                DropdownMenuItem(value: 'price_asc', child: Text(context.l10n.sortPriceLowToHigh)),
                DropdownMenuItem(value: 'price_desc', child: Text(context.l10n.sortPriceHighToLow)),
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
              decoration: InputDecoration(
                labelText: context.l10n.price,
                prefixIcon: const Icon(Icons.tune_rounded),
              ),
              items: [
                DropdownMenuItem(value: 'all', child: Text(context.l10n.anyPrice)),
                DropdownMenuItem(value: 'under_1000', child: Text(context.l10n.priceUnder1000)),
                const DropdownMenuItem(value: '1000_5000', child: Text('฿1,000–5,000')),
                DropdownMenuItem(value: 'over_5000', child: Text(context.l10n.priceOver5000)),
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
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 340 + 120 * (MediaQuery.textScalerOf(context).scale(1) - 1),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: items.take(10).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => SizedBox(
                    width: 168,
                    child: ProductCard(
                      productId: items[index].id,
                      name: items[index].name,
                      image: items[index].mainImage,
                      category: items[index].category,
                      price: items[index].price,
                      salePrice: items[index].flashSale?.salePrice,
                      saleDiscountPercent: items[index].flashSale?.discountPercent,
                      sellerName: items[index].sellerName,
                      onTap: () => ProductDetailRoute(id: items[index].id).push<void>(context),
                      onSellerTap: () =>
                          SellerProfileRoute(seller: items[index].sellerId).push<void>(context),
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
            tooltip: context.l10n.previousPage,
            onPressed: hasPrevious
                ? () => ref.read(productPageProvider.notifier).set(page - 1)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                context.l10n.catalogPageSummary(page, totalPages, total),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: context.l10n.nextPage,
            onPressed: hasNext ? () => ref.read(productPageProvider.notifier).set(page + 1) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}
