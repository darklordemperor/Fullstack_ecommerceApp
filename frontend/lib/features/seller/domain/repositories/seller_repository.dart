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

/// Domain contract for seller dashboard data (own products, orders, stats).
abstract interface class SellerRepository {
  Future<Map<String, dynamic>> stats();
  Future<SellerAnalyticsModel> analytics();

  /// One page (1-based) of the seller's products or orders, newest first.
  Future<PagedList<ProductModel>> products({int page = 1});
  Future<PagedList<OrderModel>> orders({int page = 1, OrderFilter filter = const OrderFilter()});
  Future<List<SellerCouponModel>> coupons();
  Future<InventoryMovementPage> inventoryMovements({int page = 1, int limit = 50});

  /// One page (1-based) of products customers wait for, most wanted first.
  Future<PagedList<RestockDemandModel>> restockDemand({int page = 1});

  /// One page (1-based) of how long products last, the first to run out first.
  Future<PagedList<StockForecastModel>> stockForecast({int page = 1});
  Future<SellerProfileModel> profile();
  Future<SellerProfileModel> updateProfile(SellerProfileDraft draft);

  /// Closes the shop until [until], the day it takes orders again.
  Future<SellerProfileModel> startHoliday(DateTime until, String message);
  Future<SellerProfileModel> endHoliday();
  Future<SellerCouponModel> createCoupon(SellerCouponDraft draft);
  Future<SellerCouponModel> updateCouponStatus(String couponId, String status);

  /// Carriers whose parcels are followed automatically.
  Future<List<String>> parcelCarriers();
  Future<void> updateFulfillment(
    String orderId,
    String status, {
    String? trackingCarrier,
    String? trackingNumber,
  });

  /// Cancels a paid order that is not shipped yet; the customer gets
  /// everything back. Only for the shop's owner.
  /// Cancels a paid order, or only its lines [items].
  Future<void> cancelOrder(
    String orderId,
    OrderCancelReason reason, {
    List<OrderItemModel> items = const [],
  });
}
