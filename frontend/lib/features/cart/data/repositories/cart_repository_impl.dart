import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';

/// Dio-backed implementation of [CartRepository].
class CartRepositoryImpl implements CartRepository {
  CartRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<CartModel> get() async {
    final response = await _dio.get<dynamic>('/cart');
    return CartModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> add(
    String productId,
    int quantity, {
    String? variantId,
  }) async {
    final response = await _dio.post<dynamic>(
      '/cart/add',
      data: {
        'product_id': productId,
        'quantity': quantity,
        if (variantId != null && variantId.isNotEmpty) 'variant_id': variantId,
      },
    );
    return CartModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> update(
    String productId,
    int quantity, {
    String? variantId,
  }) async {
    final response = await _dio.put<dynamic>(
      '/cart/update',
      data: {
        'product_id': productId,
        'quantity': quantity,
        if (variantId != null && variantId.isNotEmpty) 'variant_id': variantId,
      },
    );
    return CartModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> remove(String productId, {String? variantId}) async {
    final response = await _dio.delete<dynamic>(
      '/cart/remove/$productId',
      queryParameters: {
        if (variantId != null && variantId.isNotEmpty) 'variant_id': variantId,
      },
    );
    return CartModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> clear() async {
    final response = await _dio.delete<dynamic>('/cart/clear');
    return CartModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CheckoutResult> checkout(
    List<CartLineSelection> lines,
    String idempotencyKey, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
  }) async {
    final response = await _dio.post<dynamic>(
      '/cart/checkout',
      data: {
        if (lines.isNotEmpty) 'lines': lines.map((line) => line.toJson()).toList(),
        if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
        if (sellerCouponCode != null && sellerCouponCode.isNotEmpty)
          'seller_coupon_code': sellerCouponCode,
        if (platformCouponCode != null && platformCouponCode.isNotEmpty)
          'platform_coupon_code': platformCouponCode,
        if (addressId != null && addressId.isNotEmpty) 'address_id': addressId,
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return CheckoutResult.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CheckoutResult> buyNow(
    String productId,
    int quantity,
    String idempotencyKey, {
    String? variantId,
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
  }) async {
    final response = await _dio.post<dynamic>(
      '/cart/buy-now',
      data: {
        'product_id': productId,
        'quantity': quantity,
        if (variantId != null && variantId.isNotEmpty) 'variant_id': variantId,
        if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
        if (sellerCouponCode != null && sellerCouponCode.isNotEmpty)
          'seller_coupon_code': sellerCouponCode,
        if (platformCouponCode != null && platformCouponCode.isNotEmpty)
          'platform_coupon_code': platformCouponCode,
        if (addressId != null && addressId.isNotEmpty) 'address_id': addressId,
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return CheckoutResult.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> confirmMockPayment(String reference) async {
    await _dio.post<dynamic>(
      '/payments/mock/confirm',
      data: {'reference': reference},
    );
  }
}
