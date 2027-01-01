import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/bundle/domain/entities/bundle_models.dart';
import 'package:ecommerce_frontend/features/bundle/domain/repositories/bundle_repository.dart';

/// Dio-backed implementation of [BundleRepository].
class BundleRepositoryImpl implements BundleRepository {
  BundleRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<BundleOfferModel>> ofProduct(String productId) async {
    final response = await _dio.get<Object?>('/products/$productId/bundles');
    return [
      for (final item in apiPayload<List<dynamic>>(response))
        BundleOfferModel.fromJson(.from(item as Map)),
    ];
  }

  @override
  Future<List<SellerBundleModel>> mine() async {
    final response = await _dio.get<Object?>('/seller/bundles');
    return [
      for (final item in apiPayload<List<dynamic>>(response))
        SellerBundleModel.fromJson(.from(item as Map)),
    ];
  }

  @override
  Future<SellerBundleModel> create({
    required String name,
    required List<String> productIds,
    required int discountPercent,
  }) async {
    final response = await _dio.post<Object?>(
      '/seller/bundles',
      data: {'name': name, 'product_ids': productIds, 'discount_percent': discountPercent},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> remove(String id) => _dio.delete<Object?>('/seller/bundles/$id');
}
