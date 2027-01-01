import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';

/// Domain contract for product data access (storefront reads + seller CRUD).
abstract interface class ProductRepository {
  Future<ProductPageModel> list({
    String? category,
    String? search,
    String? sort,
    double? minPrice,
    double? maxPrice,
    int? minRating,
    int? page,
    int? limit,
  });
  Future<ProductModel> detail(String id);
  Future<ProductModel> create(Map<String, dynamic> body);
  Future<ProductModel> update(String id, Map<String, dynamic> body);
  Future<void> delete(String id);

  /// One of the signed-in seller's products, hidden or not.
  Future<ProductModel> own(String id);

  /// Starts a hidden product named [name] from one of the seller's own.
  Future<ProductModel> copy(String id, {required String name});

  /// Takes a product off the shop, or puts it back.
  Future<void> setHidden(String id, {required bool hidden});

  /// Hides or shows the products, or moves them to [category]: all or none.
  /// Returns how many were not that way already.
  Future<int> changeMany(List<String> ids, {bool? hidden, String? category});

  /// Changes the discount for buying several units; null removes it.
  Future<void> setQuantityDiscount(String id, QuantityDiscount? discount);

  /// Keeps a product off the shop until [publishAt].
  Future<void> schedule(String id, DateTime publishAt);
}
