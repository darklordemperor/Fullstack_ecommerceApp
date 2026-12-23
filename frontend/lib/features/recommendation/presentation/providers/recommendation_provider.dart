import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/recommendation/data/repositories/recommendation_repository_impl.dart';
import 'package:ecommerce_frontend/features/recommendation/domain/entities/related_products.dart';
import 'package:ecommerce_frontend/features/recommendation/domain/repositories/recommendation_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'recommendation_provider.g.dart';

@riverpod
RecommendationRepository recommendationRepository(Ref ref) =>
    RecommendationRepositoryImpl(ref.watch(dioProvider));

@riverpod
Future<RelatedProducts> relatedProducts(Ref ref, String productId) =>
    ref.watch(recommendationRepositoryProvider).related(productId);

/// Suggestions for the home page. They change when the page is refreshed or
/// opened again, not under the user's finger after every viewed product.
@riverpod
Future<List<ProductModel>> recommendations(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(recommendationRepositoryProvider).forMe();
}
