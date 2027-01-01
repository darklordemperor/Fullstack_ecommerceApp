import 'package:ecommerce_frontend/core/extensions/scroll_insets.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:material_ui/material_ui.dart';

/// The products of a wishlist, the customer's own or a shared one.
class WishlistGrid extends StatelessWidget {
  const WishlistGrid({required this.items, super.key});

  final List<ProductModel> items;

  @override
  Widget build(BuildContext context) {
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
        onSellerTap: () => SellerProfileRoute(seller: items[index].sellerId).push<void>(context),
      ),
    );
  }
}
