import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/recommendation/domain/entities/related_products.dart';

/// Domain contract for suggested products.
abstract interface class RecommendationRepository {
  Future<RelatedProducts> related(String productId);

  /// Suggestions from what the signed-in user viewed and wishlisted.
  Future<List<ProductModel>> forMe();
}
