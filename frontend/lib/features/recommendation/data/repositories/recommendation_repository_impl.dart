import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/recommendation/domain/entities/related_products.dart';
import 'package:ecommerce_frontend/features/recommendation/domain/repositories/recommendation_repository.dart';

/// Dio-backed implementation of [RecommendationRepository].
class RecommendationRepositoryImpl implements RecommendationRepository {
  RecommendationRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<RelatedProducts> related(String productId) async {
    final response = await _dio.get<Object?>(
      '/products/$productId/related',
      queryParameters: ApiPaths.cards,
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<List<ProductModel>> forMe() async {
    final response = await _dio.get<Object?>('/recommendations', queryParameters: ApiPaths.cards);
    return [
      for (final item in apiPayload<List<dynamic>>(response))
        ProductModel.fromJson(.from(item as Map)),
    ];
  }
}
