import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/wishlist_share_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// Dio-backed implementation of [WishlistShareRepository].
class WishlistShareRepositoryImpl implements WishlistShareRepository {
  const WishlistShareRepositoryImpl(this._dio);

  static const _own = '/users/me/wishlist-share';

  final Dio _dio;

  @override
  Future<String?> code() async {
    final response = await _dio.get<Object?>(_own);
    return switch (response.data) {
      {'data': {'code': final String code}} => code,
      _ => null,
    };
  }

  @override
  Future<String> start() async {
    final response = await _dio.put<Object?>(_own);
    return apiPayload<Map<String, dynamic>>(response)['code'] as String;
  }

  @override
  Future<void> stop() => _dio.delete<Object?>(_own);

  @override
  Future<List<ProductModel>> products(String code) async {
    final response = await _dio.get<Object?>('/wishlists/${Uri.encodeComponent(code)}');
    return apiPayload<List<dynamic>>(response)
        .map((item) => ProductModel.fromJson(.from(item as Map)))
        .toList(growable: false);
  }
}
