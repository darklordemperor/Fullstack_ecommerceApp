import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/search_option.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/search_suggestion_repository.dart';

/// Dio-backed implementation of [SearchSuggestionRepository].
class SearchSuggestionRepositoryImpl implements SearchSuggestionRepository {
  SearchSuggestionRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<SearchOption>> suggest(String text) async {
    final response = await _dio.get<Object?>('/products/suggestions', queryParameters: {'q': text});
    final data = apiPayload<Map<String, dynamic>>(response);
    return [
      for (final product in data['products'] as List<dynamic>? ?? const [])
        ProductOption.fromJson(product as Map<String, dynamic>),
      for (final shop in data['shops'] as List<dynamic>? ?? const [])
        ShopOption.fromJson(shop as Map<String, dynamic>),
    ];
  }
}
