import 'dart:async';
import 'dart:math';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/checkout/data/payment_presenter.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cart_provider.g.dart';

@Riverpod(keepAlive: true)
CartRepository cartRepository(Ref ref) => CartRepositoryImpl(ref.watch(dioProvider));

@Riverpod(keepAlive: true)
PaymentPresenter paymentPresenter(Ref ref) => StripePaymentPresenter();

/// Owns all cart mutations so widgets never talk to the repository directly.
///
/// Quantity changes and removals are applied optimistically: the local state
/// updates immediately, then is replaced by the server's authoritative cart.
/// On failure the previous state is restored and the error is rethrown so the
/// caller can surface it.
@Riverpod(keepAlive: true)
class Cart extends _$Cart {
  final Map<String, String> _pendingCheckoutKeys = {};
  bool _checkoutInFlight = false;

  CartRepository get _repository => ref.read(cartRepositoryProvider);

  @override
  Future<CartModel> build() {
    ref.watch(sessionEpochProvider);
    return ref.watch(cartRepositoryProvider).get();
  }

  Future<void> add(String productId, int quantity, {String? variantId}) async {
    state = AsyncData(
      await _repository.add(productId, quantity, variantId: variantId),
    );
    unawaited(
      AnalyticsLog.event(
        'add_to_cart',
        parameters: {
          'item_id': productId,
          'quantity': quantity,
          if (variantId != null && variantId.isNotEmpty) 'item_variant': variantId,
        },
      ),
    );
  }

  Future<void> updateQuantity(
    String productId,
    int quantity, {
    String? variantId,
  }) async {
    await _applyOptimistically(
      (cart) => CartModel(
        id: cart.id,
        items: [
          for (final item in cart.items)
            if (item.productId == productId && item.variantId == (variantId ?? ''))
              item.copyWith(quantity: quantity)
            else
              item,
        ],
      ),
      () => _repository.update(productId, quantity, variantId: variantId),
    );
  }

  Future<void> remove(String productId, {String? variantId}) async {
    await _applyOptimistically(
      (cart) => CartModel(
        id: cart.id,
        items: cart.items
            .where(
              (item) => item.productId != productId || item.variantId != (variantId ?? ''),
            )
            .toList(),
      ),
      () => _repository.remove(productId, variantId: variantId),
    );
  }

  Future<CheckoutResult?> checkout(
    List<CartLineSelection> lines, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
  }) async {
    if (_checkoutInFlight) return null;
    _checkoutInFlight = true;
    final fingerprint = 'cart:${[
      ...lines.map((line) => line.lineId),
    ]..sort()}:coupon:${couponCode ?? ''}'
        ':seller-coupon:${sellerCouponCode ?? ''}'
        ':platform-coupon:${platformCouponCode ?? ''}'
        // A different address is a different checkout, so it needs a new
        // key; the API rejects key reuse with another address_id.
        ':address:${addressId ?? ''}';
    final key = _pendingCheckoutKeys.putIfAbsent(fingerprint, _newIdempotencyKey);
    final previous = state;
    final selectedLineIds = lines.map((line) => line.lineId).toSet();
    final value = previous.value?.selectedTotal(selectedLineIds) ?? 0;
    unawaited(
      AnalyticsLog.event(
        'begin_checkout',
        parameters: {
          'currency': 'THB',
          'value': value,
          'item_count': lines.length,
          'coupon_count': [
            couponCode,
            sellerCouponCode,
            platformCouponCode,
          ].where((code) => code?.isNotEmpty == true).length,
        },
      ),
    );
    state = const AsyncLoading<CartModel>();
    CheckoutResult? createdCheckout;
    try {
      final result = await _repository.checkout(
        lines,
        key,
        couponCode: couponCode,
        sellerCouponCode: sellerCouponCode,
        platformCouponCode: platformCouponCode,
        addressId: addressId,
      );
      createdCheckout = result;
      await ref.read(paymentPresenterProvider).present(result.payment);
      if (result.payment.isMock) {
        await _repository.confirmMockPayment(result.payment.reference);
      }
      state = AsyncData(result.cart ?? previous.requireValue);
      _pendingCheckoutKeys.remove(fingerprint);
      unawaited(
        AnalyticsLog.event(
          'purchase',
          parameters: {
            'transaction_id': result.payment.reference,
            'currency': 'THB',
            'value': value,
            'orders_created': result.ordersCreated,
            'payment_provider': result.payment.provider,
          },
        ),
      );
      return result;
    } catch (error, stackTrace) {
      state = previous;
      if (createdCheckout != null) {
        Error.throwWithStackTrace(
          CheckoutAttemptException(cause: error, result: createdCheckout),
          stackTrace,
        );
      }
      rethrow;
    } finally {
      _checkoutInFlight = false;
    }
  }

  Future<CheckoutResult?> buyNow(
    String productId,
    int quantity, {
    String? variantId,
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
  }) async {
    if (_checkoutInFlight) return null;
    _checkoutInFlight = true;
    final fingerprint = 'buy-now:$productId:${variantId ?? ''}:$quantity'
        ':coupon:${couponCode ?? ''}'
        ':seller-coupon:${sellerCouponCode ?? ''}'
        ':platform-coupon:${platformCouponCode ?? ''}'
        ':address:${addressId ?? ''}';
    final key = _pendingCheckoutKeys.putIfAbsent(fingerprint, _newIdempotencyKey);
    final previous = state;
    final matchedItem = previous.value?.items
        .where(
          (item) => item.productId == productId && item.variantId == (variantId ?? ''),
        )
        .firstOrNull;
    final value = (matchedItem?.price ?? 0) * quantity;
    unawaited(
      AnalyticsLog.event(
        'begin_checkout',
        parameters: {
          'currency': 'THB',
          'value': value,
          'item_count': 1,
          'coupon_count': [
            couponCode,
            sellerCouponCode,
            platformCouponCode,
          ].where((code) => code?.isNotEmpty == true).length,
        },
      ),
    );
    state = const AsyncLoading<CartModel>();
    CheckoutResult? createdCheckout;
    try {
      final result = await _repository.buyNow(
        productId,
        quantity,
        key,
        variantId: variantId,
        couponCode: couponCode,
        sellerCouponCode: sellerCouponCode,
        platformCouponCode: platformCouponCode,
        addressId: addressId,
      );
      createdCheckout = result;
      await ref.read(paymentPresenterProvider).present(result.payment);
      if (result.payment.isMock) {
        await _repository.confirmMockPayment(result.payment.reference);
      }
      _pendingCheckoutKeys.remove(fingerprint);
      state = previous;
      unawaited(
        AnalyticsLog.event(
          'purchase',
          parameters: {
            'transaction_id': result.payment.reference,
            'currency': 'THB',
            'value': value,
            'orders_created': result.ordersCreated,
            'payment_provider': result.payment.provider,
          },
        ),
      );
      return result;
    } catch (error, stackTrace) {
      state = previous;
      if (createdCheckout != null) {
        Error.throwWithStackTrace(
          CheckoutAttemptException(cause: error, result: createdCheckout),
          stackTrace,
        );
      }
      rethrow;
    } finally {
      _checkoutInFlight = false;
    }
  }

  String _newIdempotencyKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256), growable: false);
    final randomHex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${DateTime.now().microsecondsSinceEpoch}-$randomHex';
  }

  Future<void> _applyOptimistically(
    CartModel Function(CartModel cart) localChange,
    Future<CartModel> Function() request,
  ) async {
    final current = state.value;
    if (current == null) return;
    final previous = state;
    state = AsyncData(localChange(current));
    try {
      state = AsyncData(await request());
    } catch (_) {
      state = previous;
      rethrow;
    }
  }
}
