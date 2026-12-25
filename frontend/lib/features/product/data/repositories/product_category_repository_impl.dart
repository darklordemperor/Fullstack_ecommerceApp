import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_category.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_category_repository.dart';

class ProductCategoryRepositoryImpl implements ProductCategoryRepository {
  const ProductCategoryRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<ProductCategory>> list() async {
    final response = await _dio.get<Object?>('/categories');
    final data = apiPayload<Map<String, dynamic>>(response);
    return (data['items'] as List<dynamic>)
        .map((item) => ProductCategory.fromJson(.from(item as Map)))
        .toList(growable: false);
  }
}
