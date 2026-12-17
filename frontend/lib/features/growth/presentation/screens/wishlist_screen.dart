import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/scroll_insets.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/following_sellers_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The wishlist tab root: saved products, and the followed shops beside
    // them. It has no back button; the bottom bar leaves it.
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.wishlist),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.wishlist),
              Tab(key: AppWidgetKeys.savedFollowingTab, text: l10n.following),
            ],
          ),
        ),
        body: const TabBarView(children: [WishlistProductGrid(), FollowingSellersList()]),
      ),
    );
  }
}

class WishlistProductGrid extends ConsumerWidget {
  const WishlistProductGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistProvider);
    return ResponsiveCenter(
      child: RefreshIndicator(
        onRefresh: () => ref.refresh(wishlistProvider.future),
        child: wishlist.when(
          loading: () => const AppSkeletonProductGrid(),
          error: (error, _) => AppErrorState(
            message: friendlyError(error, context.l10n),
            onRetry: () => ref.invalidate(wishlistProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.sizeOf(context).height * .18),
                  AppEmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: context.l10n.yourWishlistIsEmpty,
                    message: context.l10n.saveProductsHereSoYouCan,
                  ),
                ],
              );
            }
            return GridView.builder(
              padding: context.clearBottomInset(const .all(16)),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210,
                childAspectRatio: .64,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
              ),
              itemCount: items.length,
              itemBuilder: (_, index) => ProductCard(
                heroImage: true,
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
            );
          },
        ),
      ),
    );
  }
}
