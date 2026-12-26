import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_repository.dart';

/// Dio-backed implementation of [ProductRepository].
class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<ProductPageModel> list({
    String? category,
    String? search,
    String? sort,
    double? minPrice,
    double? maxPrice,
    int? minRating,
    int? page,
    int? limit,
  }) async {
    final response = await _dio.get<Object?>(
      '/products',
      queryParameters: {
        'category': ?category,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
        'min_price': ?minPrice,
        'max_price': ?maxPrice,
        'min_rating': ?minRating,
        'page': page ?? 1,
        'limit': limit ?? 20,
        ...ApiPaths.cards,
      },
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ProductModel> detail(String id) async {
    final response = await _dio.get<Object?>('/products/$id');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ProductModel> create(Map<String, dynamic> body) async {
    final response = await _dio.post<Object?>('/products', data: body);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ProductModel> update(String id, Map<String, dynamic> body) async {
    final response = await _dio.put<Object?>('/products/$id', data: body);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> delete(String id) async {
    await _dio.delete<Object?>('/products/$id');
  }

  @override
  Future<ProductModel> own(String id) async {
    final response = await _dio.get<Object?>('/seller/products/$id');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> setHidden(String id, {required bool hidden}) async {
    final path = '/seller/products/$id/hidden';
    await (hidden ? _dio.put<Object?>(path) : _dio.delete<Object?>(path));
  }

  @override
  Future<void> schedule(String id, DateTime publishAt) async {
    await _dio.put<Object?>(
      '/seller/products/$id/hidden',
      data: {'publish_at': publishAt.toUtc().toIso8601String()},
    );
  }
}
