import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';

/// Domain contract for seller dashboard data (own products, orders, stats).
abstract interface class SellerRepository {
  Future<Map<String, dynamic>> stats();
  Future<SellerAnalyticsModel> analytics();
  Future<List<ProductModel>> products();
  Future<List<OrderModel>> orders();
  Future<List<SellerCouponModel>> coupons();
  Future<InventoryMovementPage> inventoryMovements({int page = 1, int limit = 50});
  Future<SellerProfileModel> profile();
  Future<SellerProfileModel> updateProfile(SellerProfileDraft draft);
  Future<SellerCouponModel> createCoupon(SellerCouponDraft draft);
  Future<SellerCouponModel> updateCouponStatus(String couponId, String status);
  Future<void> updateFulfillment(
    String orderId,
    String status, {
    String? trackingCarrier,
    String? trackingNumber,
  });
}
