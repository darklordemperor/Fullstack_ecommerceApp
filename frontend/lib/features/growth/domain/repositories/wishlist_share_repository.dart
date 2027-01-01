import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// The link a customer shares the wishlist by.
abstract interface class WishlistShareRepository {
  /// The code of the customer's own link, null while the wishlist is private.
  Future<String?> code();

  /// Shares the wishlist and returns the code; the same one when repeated.
  Future<String> start();

  /// Makes the wishlist private; the link never works again.
  Future<void> stop();

  /// The products behind somebody's link.
  Future<List<ProductModel>> products(String code);
}
