import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_news.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_news_repository.dart';

/// Dio-backed implementation of [ShopNewsRepository].
class ShopNewsRepositoryImpl implements ShopNewsRepository {
  ShopNewsRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<ShopNews>> ofShop(String sellerKey) async {
    final response = await _dio.get<Object?>('/sellers/$sellerKey/news');
    return [
      for (final item in apiPayload<List<dynamic>>(response).cast<Map<String, dynamic>>())
        .fromJson(item),
    ];
  }

  @override
  Future<ShopNewsOverview> mine() async {
    final response = await _dio.get<Object?>('/seller/news');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> send(String text, {String? productId}) =>
      _dio.post<Object?>('/seller/news', data: {'text': text, 'product_id': ?productId});

  @override
  Future<void> remove(String id) => _dio.delete<Object?>('/seller/news/$id');
}
