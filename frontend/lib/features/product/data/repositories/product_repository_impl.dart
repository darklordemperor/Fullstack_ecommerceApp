import 'package:dio/dio.dart';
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
    int? page,
    int? limit,
  }) async {
    final response = await _dio.get<dynamic>(
      '/products',
      queryParameters: {
        if (category != null && category != 'All') 'category': category,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sort != null && sort.isNotEmpty) 'sort': sort,
        if (minPrice != null) 'min_price': minPrice,
        if (maxPrice != null) 'max_price': maxPrice,
        'page': page ?? 1,
        'limit': limit ?? 20,
      },
    );
    return ProductPageModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<ProductModel> detail(String id) async {
    final response = await _dio.get<dynamic>('/products/$id');
    return ProductModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ProductModel> create(Map<String, dynamic> body) async {
    final response = await _dio.post<dynamic>('/products', data: body);
    return ProductModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ProductModel> update(String id, Map<String, dynamic> body) async {
    final response = await _dio.put<dynamic>('/products/$id', data: body);
    return ProductModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> delete(String id) async {
    await _dio.delete<dynamic>('/products/$id');
  }
}
