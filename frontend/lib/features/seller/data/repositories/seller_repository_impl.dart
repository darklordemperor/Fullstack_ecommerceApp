import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/restock_demand_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/stock_forecast_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_repository.dart';

/// Dio-backed implementation of [SellerRepository].
class SellerRepositoryImpl implements SellerRepository {
  SellerRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> stats() async {
    final response = await _dio.get<Object?>('/seller/stats');
    return apiPayload<Map<String, dynamic>>(response);
  }

  @override
  Future<SellerAnalyticsModel> analytics() async {
    final response = await _dio.get<Object?>('/seller/analytics');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PagedList<ProductModel>> products({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/products',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, ProductModel.fromJson);
  }

  @override
  Future<PagedList<OrderModel>> orders({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async {
    final response = await _dio.get<Object?>(
      '/seller/orders',
      queryParameters: {
        ...listPageQuery(page, search: filter.search),
        if (filter.group.statuses.isNotEmpty) 'status': filter.group.statuses.join(','),
        ...ApiPaths.cards,
      },
    );
    return apiPagedList(response, OrderModel.fromJson);
  }

  @override
  Future<List<SellerCouponModel>> coupons() async {
    final response = await _dio.get<Object?>('/seller/coupons');
    final data = apiPayload<Map<String, dynamic>>(response);
    final items = data['items'] as List<dynamic>? ?? const <dynamic>[];
    return items
        .map((item) => SellerCouponModel.fromJson(.from(item as Map)))
        .toList(growable: false);
  }

  @override
  Future<InventoryMovementPage> inventoryMovements({int page = 1, int limit = 50}) async {
    final response = await _dio.get<Object?>(
      '/seller/inventory-movements',
      queryParameters: {'page': page, 'limit': limit},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PagedList<RestockDemandModel>> restockDemand({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/restock-demand',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, RestockDemandModel.fromJson);
  }

  @override
  Future<PagedList<StockForecastModel>> stockForecast({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/stock-forecast',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, StockForecastModel.fromJson);
  }

  @override
  Future<SellerProfileModel> profile() async {
    final response = await _dio.get<Object?>('/seller/profile');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<SellerProfileModel> updateProfile(SellerProfileDraft draft) async {
    final response = await _dio.put<Object?>('/seller/profile', data: draft.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<SellerProfileModel> startHoliday(DateTime until, String message) async {
    final response = await _dio.put<Object?>(
      '/seller/holiday',
      data: {'until': until.toIso8601String().substring(0, 10), 'message': message},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<SellerProfileModel> endHoliday() async {
    final response = await _dio.delete<Object?>('/seller/holiday');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<SellerCouponModel> createCoupon(SellerCouponDraft draft) async {
    final response = await _dio.post<Object?>('/seller/coupons', data: draft.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<SellerCouponModel> updateCouponStatus(String couponId, String status) async {
    final response = await _dio.patch<Object?>(
      '/seller/coupons/$couponId/status',
      data: {'status': status},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<List<String>> parcelCarriers() async {
    final response = await _dio.get<Object?>('/seller/parcel-carriers');
    return .from(apiPayload<List<dynamic>>(response));
  }

  @override
  Future<void> updateFulfillment(
    String orderId,
    String status, {
    String? trackingCarrier,
    String? trackingNumber,
  }) async {
    await _dio.put<Object?>(
      '/seller/orders/$orderId/fulfillment',
      data: {
        'status': status,
        'tracking_carrier': ?trackingCarrier,
        'tracking_number': ?trackingNumber,
      },
    );
  }

  @override
  Future<void> cancelOrder(
    String orderId,
    OrderCancelReason reason, {
    List<OrderItemModel> items = const [],
  }) async {
    await _dio.post<Object?>(
      '/seller/orders/$orderId/cancel',
      data: {
        'reason': reason.wireName,
        if (items.isNotEmpty)
          'items': [
            for (final item in items) {'product_id': item.productId, 'variant_id': item.variantId},
          ],
      },
    );
  }
}
