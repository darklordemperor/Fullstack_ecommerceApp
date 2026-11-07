import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(tr(ref, 'Wishlist', 'รายการโปรด')),
      ),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(wishlistProvider.future),
          child: wishlist.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorState(
              message: friendlyError(error),
              onRetry: () => ref.invalidate(wishlistProvider),
            ),
            data: (items) {
              if (items.isEmpty) {
                return ListView(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * .18),
                    AppEmptyState(
                      icon: Icons.favorite_border_rounded,
                      title: tr(
                        ref,
                        'Your wishlist is empty',
                        'ยังไม่มีสินค้าโปรด',
                      ),
                      message: tr(
                        ref,
                        'Save products here so you can find them quickly.',
                        'บันทึกสินค้าที่สนใจเพื่อกลับมาดูได้ง่าย',
                      ),
                    ),
                  ],
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 210,
                  childAspectRatio: .64,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                ),
                itemCount: items.length,
                itemBuilder: (_, index) => ProductCard(
                  product: items[index],
                  onTap: () => ProductDetailRoute(
                    id: items[index].id,
                  ).push<void>(context),
                  onSellerTap: () => SellerProfileRoute(
                    seller: items[index].sellerId,
                  ).push<void>(context),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
