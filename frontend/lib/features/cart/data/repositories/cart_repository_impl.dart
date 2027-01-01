import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';

/// Dio-backed implementation of [CartRepository].
class CartRepositoryImpl implements CartRepository {
  CartRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<CartModel> get() async {
    final response = await _dio.get<Object?>('/cart');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> add(String productId, int quantity, {String? variantId}) async {
    final response = await _dio.post<Object?>(
      '/cart/add',
      data: {
        'product_id': productId,
        'quantity': quantity,
        if (variantId != null && variantId.isNotEmpty) 'variant_id': variantId,
      },
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<BuyAgainResult> buyAgain(String orderId) async {
    final response = await _dio.post<Object?>('/orders/$orderId/buy-again');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> update(String productId, int quantity, {String? variantId}) async {
    final response = await _dio.put<Object?>(
      '/cart/update',
      data: {
        'product_id': productId,
        'quantity': quantity,
        if (variantId != null && variantId.isNotEmpty) 'variant_id': variantId,
      },
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> remove(String productId, {String? variantId}) async {
    final response = await _dio.delete<Object?>(
      '/cart/remove/$productId',
      queryParameters: {if (variantId != null && variantId.isNotEmpty) 'variant_id': variantId},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> clear() async {
    final response = await _dio.delete<Object?>('/cart/clear');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> saveForLater(CartLineSelection line) async {
    final response = await _dio.post<Object?>('/cart/save-for-later', data: line.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> moveToCart(CartLineSelection line) async {
    final response = await _dio.post<Object?>('/cart/move-to-cart', data: line.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CartModel> removeSaved(CartLineSelection line) async {
    final response = await _dio.delete<Object?>(
      '/cart/saved/${line.productId}',
      queryParameters: {if (line.variantId.isNotEmpty) 'variant_id': line.variantId},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CheckoutResult> checkout(
    List<CartLineSelection> lines,
    String idempotencyKey, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
    int points = 0,
  }) async {
    final response = await _dio.post<Object?>(
      '/cart/checkout',
      data: {
        if (lines.isNotEmpty) 'lines': lines.map((line) => line.toJson()).toList(),
        if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
        if (sellerCouponCode != null && sellerCouponCode.isNotEmpty)
          'seller_coupon_code': sellerCouponCode,
        if (platformCouponCode != null && platformCouponCode.isNotEmpty)
          'platform_coupon_code': platformCouponCode,
        if (addressId != null && addressId.isNotEmpty) 'address_id': addressId,
        if (points > 0) 'points': points,
        if (notes.isNotEmpty)
          'notes': [
            for (final MapEntry(:key, :value) in notes.entries) {'seller_id': key, 'note': value},
          ],
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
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
    String note = '',
    int points = 0,
  }) async {
    final response = await _dio.post<Object?>(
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
        if (note.isNotEmpty) 'note': note,
        if (points > 0) 'points': points,
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> confirmMockPayment(String reference) async {
    await _dio.post<Object?>('/payments/mock/confirm', data: {'reference': reference});
  }
}
