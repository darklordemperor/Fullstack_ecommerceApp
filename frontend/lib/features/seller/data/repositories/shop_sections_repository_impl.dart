import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_sections_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_sections_repository.dart';

/// Dio-backed implementation of [ShopSectionsRepository].
class ShopSectionsRepositoryImpl implements ShopSectionsRepository {
  ShopSectionsRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<ShopSectionsView> ofShop(String sellerKey) async {
    final response = await _dio.get<Object?>('/sellers/$sellerKey/sections');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ShopSectionsModel> mine() async {
    final response = await _dio.get<Object?>('/seller/shop-sections');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ShopSectionsModel> save(ShopSectionsModel sections) async {
    final response = await _dio.put<Object?>('/seller/shop-sections', data: sections.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
