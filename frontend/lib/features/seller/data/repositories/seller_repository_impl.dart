import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_repository.dart';

/// Dio-backed implementation of [SellerRepository].
class SellerRepositoryImpl implements SellerRepository {
  SellerRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> stats() async {
    final response = await _dio.get<dynamic>('/seller/stats');
    return apiPayload<Map<String, dynamic>>(response);
  }

  @override
  Future<SellerAnalyticsModel> analytics() async {
    final response = await _dio.get<dynamic>('/seller/analytics');
    return SellerAnalyticsModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<List<ProductModel>> products() async {
    final response = await _dio.get<dynamic>('/seller/products');
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data.map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  @override
  Future<List<OrderModel>> orders() async {
    final response = await _dio.get<dynamic>('/seller/orders');
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data
        .map(
          (item) => OrderModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<List<SellerCouponModel>> coupons() async {
    final response = await _dio.get<dynamic>('/seller/coupons');
    final data = apiPayload<Map<String, dynamic>>(response);
    final items = data['items'] as List<dynamic>? ?? const <dynamic>[];
    return items
        .map(
          (item) => SellerCouponModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<InventoryMovementPage> inventoryMovements({
    int page = 1,
    int limit = 50,
  }) async {
    final response = await _dio.get<dynamic>(
      '/seller/inventory-movements',
      queryParameters: {'page': page, 'limit': limit},
    );
    return InventoryMovementPage.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<SellerProfileModel> profile() async {
    final response = await _dio.get<dynamic>('/seller/profile');
    return SellerProfileModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<SellerProfileModel> updateProfile(SellerProfileDraft draft) async {
    final response = await _dio.put<dynamic>(
      '/seller/profile',
      data: draft.toJson(),
    );
    return SellerProfileModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<SellerCouponModel> createCoupon(SellerCouponDraft draft) async {
    final response = await _dio.post<dynamic>(
      '/seller/coupons',
      data: draft.toJson(),
    );
    return SellerCouponModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<SellerCouponModel> updateCouponStatus(
    String couponId,
    String status,
  ) async {
    final response = await _dio.patch<dynamic>(
      '/seller/coupons/$couponId/status',
      data: {'status': status},
    );
    return SellerCouponModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<void> updateFulfillment(
    String orderId,
    String status, {
    String? trackingCarrier,
    String? trackingNumber,
  }) async {
    await _dio.put<dynamic>(
      '/seller/orders/$orderId/fulfillment',
      data: {
        'status': status,
        if (trackingCarrier != null) 'tracking_carrier': trackingCarrier,
        if (trackingNumber != null) 'tracking_number': trackingNumber,
      },
    );
  }
}
