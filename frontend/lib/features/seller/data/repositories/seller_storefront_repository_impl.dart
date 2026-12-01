import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_storefront_repository.dart';

class SellerStorefrontRepositoryImpl implements SellerStorefrontRepository {
  SellerStorefrontRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<SellerProfileModel> profile(String sellerKey) async {
    final response = await _dio.get<Object?>('/sellers/${Uri.encodeComponent(sellerKey)}');
    return SellerProfileModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<ProductPageModel> products(
    String sellerKey, {
    int page = 1,
    int limit = 24,
    String search = '',
    String category = '',
    String sort = 'newest',
  }) async {
    final response = await _dio.get<Object?>(
      '/sellers/${Uri.encodeComponent(sellerKey)}/products',
      queryParameters: {
        'page': page,
        'limit': limit,
        'sort': sort,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (category.trim().isNotEmpty) 'category': category.trim(),
      },
    );
    return ProductPageModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<List<ShopVoucherModel>> vouchers(String sellerKey) async {
    final response = await _dio.get<Object?>(
      '/sellers/${Uri.encodeComponent(sellerKey)}/vouchers',
    );
    return apiPayload<List<dynamic>>(response)
        .map(
          (item) => ShopVoucherModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<SellerFollowStatusModel> followStatus(String sellerKey) async {
    final response = await _dio.get<Object?>(
      '/sellers/${Uri.encodeComponent(sellerKey)}/follow-status',
    );
    return SellerFollowStatusModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<SellerFollowStatusModel> follow(String sellerKey) async {
    final response = await _dio.put<Object?>(
      '/sellers/${Uri.encodeComponent(sellerKey)}/follow',
    );
    return SellerFollowStatusModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<SellerFollowStatusModel> unfollow(String sellerKey) async {
    final response = await _dio.delete<Object?>(
      '/sellers/${Uri.encodeComponent(sellerKey)}/follow',
    );
    return SellerFollowStatusModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<SellerFollowStatusModel> setNotifications(
    String sellerKey, {
    required bool enabled,
  }) async {
    final response = await _dio.patch<Object?>(
      '/sellers/${Uri.encodeComponent(sellerKey)}/follow/notifications',
      data: {'enabled': enabled},
    );
    return SellerFollowStatusModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<FollowedSellerPageModel> followedSellers({
    int page = 1,
    int limit = 50,
  }) async {
    final response = await _dio.get<Object?>(
      '/users/me/followed-sellers',
      queryParameters: {'page': page, 'limit': limit},
    );
    return FollowedSellerPageModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }
}
