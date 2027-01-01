import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_sections_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the shop features, then its own sections. Shows nothing while there
/// are none or they cannot be read.
class ShopSectionRails extends ConsumerWidget {
  const ShopSectionRails({required this.sellerKey, required this.onProductTap, super.key});

  final String sellerKey;
  final ValueChanged<String> onProductTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(shopSectionsProvider(sellerKey).select((state) => state.value));
    if (shown == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (shown.featured.isNotEmpty)
          ShopSectionRail(
            title: context.l10n.shopFeatured,
            icon: Icons.push_pin_outlined,
            products: shown.featured,
            onProductTap: onProductTap,
          ),
        for (final section in shown.sections)
          ShopSectionRail(
            title: section.name,
            icon: Icons.collections_bookmark_outlined,
            products: section.products,
            onProductTap: onProductTap,
          ),
      ],
    );
  }
}

/// One of the shop's groups of products, side by side.
class ShopSectionRail extends StatelessWidget {
  const ShopSectionRail({
    required this.title,
    required this.icon,
    required this.products,
    required this.onProductTap,
    super.key,
  });

  final String title;
  final IconData icon;
  final List<ProductModel> products;
  final ValueChanged<String> onProductTap;

  @override
  Widget build(BuildContext context) => SellerProductRail(
    title: title,
    icon: icon,
    products: [
      for (final product in products)
        ProductCard(
          key: AppWidgetKeys.storefrontProduct(title, product.id),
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
  );
}
