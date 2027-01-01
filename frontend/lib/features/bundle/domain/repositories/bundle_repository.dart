import 'package:ecommerce_frontend/features/bundle/domain/entities/bundle_models.dart';

/// Domain contract for products sold together for less.
abstract interface class BundleRepository {
  /// The bundles with a product that can be bought now.
  Future<List<BundleOfferModel>> ofProduct(String productId);

  Future<List<SellerBundleModel>> mine();

  Future<SellerBundleModel> create({
    required String name,
    required List<String> productIds,
    required int discountPercent,
  });

  Future<void> remove(String id);
}
