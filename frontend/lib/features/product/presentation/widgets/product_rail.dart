import 'dart:math';

import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// A titled row of products to scroll sideways. Shows nothing without any.
class ProductRail extends StatelessWidget {
  const ProductRail({
    super.key,
    required this.title,
    required this.products,
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
  });

  final String title;
  final List<ProductModel> products;

  /// Space beside the title and before the first card.
  final EdgeInsets margin;

  static const _longest = 12;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Padding(
            padding: margin,
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 340 + 120 * (MediaQuery.textScalerOf(context).scale(1) - 1),
            child: ListView.separated(
              padding: margin,
              scrollDirection: .horizontal,
              itemCount: min(products.length, _longest),
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, index) {
                final product = products[index];
                return SizedBox(
                  width: 168,
                  child: ProductCard(
                    productId: product.id,
                    name: product.name,
                    image: product.mainImage,
                    category: product.category,
                    price: product.price,
                    salePrice: product.flashSale?.salePrice,
                    saleDiscountPercent: product.flashSale?.discountPercent,
                    sellerName: product.sellerName,
                    onTap: () => ProductDetailRoute(id: product.id).push<void>(context),
                    onSellerTap: () =>
                        SellerProfileRoute(seller: product.sellerId).push<void>(context),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
