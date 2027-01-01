import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/checkout/data/payment_presenter.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cart_provider.g.dart';

final _idempotencyRandom = Random.secure();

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
  /// What is being bought, to the key its checkout was sent with. A key stays
  /// until that checkout is paid, so a retry can never order twice.
  final Map<String, String> _pendingCheckoutKeys = {};

  /// Created orders that are not paid yet, to what they bought.
  final Map<String, String> _unpaidOrders = {};
  bool _checkoutInFlight = false;

  CartRepository get _repository => ref.read(cartRepositoryProvider);

  @override
  Future<CartModel> build() async {
    ref.watch(sessionEpochProvider);
    listenSelf((_, next) {
      if (next case AsyncData(value: final cart)) {
        ref.read(tabBadgesProvider.notifier).showCart(cart.count);
      }
    });
    final changes = _changes;
    final loaded = await ref.read(cartRepositoryProvider).get();
    // Adding a product opens the cart too, and its answer is the newer one.
    if (!ref.mounted) return loaded;
    return changes == _changes ? loaded : state.value ?? loaded;
  }

  /// Counts the carts that answers to changes brought.
  int _changes = 0;

  void _show(CartModel cart) {
    _changes++;
    state = AsyncData(cart);
  }

  Future<void> add(String productId, int quantity, {String? variantId}) async {
    final repository = ref.read(cartRepositoryProvider);
    _show(await repository.add(productId, quantity, variantId: variantId));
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

  /// Puts a past order back into the cart; the result says what is missing.
  Future<BuyAgainResult> buyAgain(String orderId) async {
    final result = await _repository.buyAgain(orderId);
    if (ref.mounted) _show(result.cart);
    return result;
  }

  Future<void> updateQuantity(String productId, int quantity, {String? variantId}) async {
    final repository = ref.read(cartRepositoryProvider);
    await _applyOptimistically(
      (cart) => cart.copyWith(
        items: [
          for (final item in cart.items)
            if (item.productId == productId && item.variantId == (variantId ?? ''))
              item.copyWith(quantity: quantity)
            else
              item,
        ],
      ),
      () => repository.update(productId, quantity, variantId: variantId),
    );
  }

  Future<void> remove(String productId, {String? variantId}) async {
    final repository = ref.read(cartRepositoryProvider);
    await _applyOptimistically(
      (cart) => cart.copyWith(
        items: cart.items
            .where((item) => item.productId != productId || item.variantId != (variantId ?? ''))
            .toList(),
      ),
      () => repository.remove(productId, variantId: variantId),
    );
  }

  /// Sets a cart line aside for later.
  Future<void> saveForLater(CartItemModel item) async {
    final repository = ref.read(cartRepositoryProvider);
    await _applyOptimistically(
      (cart) => cart.copyWith(
        items: [
          for (final other in cart.items)
            if (other.lineId != item.lineId) other,
        ],
        savedItems: [
          SavedCartItem(line: item, stock: item.quantity),
          for (final saved in cart.savedItems)
            if (saved.lineId != item.lineId) saved,
        ],
      ),
      () => repository.saveForLater(item.selection),
    );
  }

  /// Puts a saved line back into the cart and returns how many units went in:
  /// fewer than were saved when the stock ran low.
  Future<int> moveToCart(SavedCartItem saved) async {
    final line = saved.line.selection;
    final before = state.value?.quantityOf(line) ?? 0;
    final cart = await _repository.moveToCart(line);
    if (ref.mounted) _show(cart);
    return cart.quantityOf(line) - before;
  }

  Future<void> removeSaved(SavedCartItem saved) async {
    final repository = ref.read(cartRepositoryProvider);
    await _applyOptimistically(
      (cart) => cart.copyWith(
        savedItems: [
          for (final other in cart.savedItems)
            if (other.lineId != saved.lineId) other,
        ],
      ),
      () => repository.removeSaved(saved.line.selection),
    );
  }

  Future<CheckoutResult?> checkout(
    List<CartLineSelection> lines, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
    int points = 0,
  }) async {
    if (_checkoutInFlight) return null;
    _checkoutInFlight = true;
    final fingerprint =
        'cart:${[...lines.map((line) => line.lineId)]..sort()}:coupon:${couponCode ?? ''}'
        ':seller-coupon:${sellerCouponCode ?? ''}'
        ':platform-coupon:${platformCouponCode ?? ''}'
        // A different address is a different checkout, so it needs a new
        // key; the API rejects key reuse with another address_id.
        ':address:${addressId ?? ''}'
        ':notes:$notes'
        ':points:$points';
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
      final result = await _order(
        fingerprint,
        (key) => _repository.checkout(
          lines,
          key,
          couponCode: couponCode,
          sellerCouponCode: sellerCouponCode,
          platformCouponCode: platformCouponCode,
          addressId: addressId,
          notes: notes,
          points: points,
        ),
      );
      createdCheckout = result;
      await _pay(result.payment);
      if (!ref.mounted) return result;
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
      if (ref.mounted) state = previous;
      if (createdCheckout != null) {
        for (final orderId in createdCheckout.orderIds) {
          _unpaidOrders[orderId] = fingerprint;
        }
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
    String note = '',
    int points = 0,
  }) async {
    if (_checkoutInFlight) return null;
    _checkoutInFlight = true;
    final fingerprint =
        'buy-now:$productId:${variantId ?? ''}:$quantity'
        ':coupon:${couponCode ?? ''}'
        ':seller-coupon:${sellerCouponCode ?? ''}'
        ':platform-coupon:${platformCouponCode ?? ''}'
        ':address:${addressId ?? ''}'
        ':note:$note'
        ':points:$points';
    final previous = state;
    final matchedItem = previous.value?.items
        .where((item) => item.productId == productId && item.variantId == (variantId ?? ''))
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
      final result = await _order(
        fingerprint,
        (key) => _repository.buyNow(
          productId,
          quantity,
          key,
          variantId: variantId,
          couponCode: couponCode,
          sellerCouponCode: sellerCouponCode,
          platformCouponCode: platformCouponCode,
          addressId: addressId,
          note: note,
          points: points,
        ),
      );
      createdCheckout = result;
      await _pay(result.payment);
      _pendingCheckoutKeys.remove(fingerprint);
      if (!ref.mounted) return result;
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
      if (ref.mounted) state = previous;
      if (createdCheckout != null) {
        for (final orderId in createdCheckout.orderIds) {
          _unpaidOrders[orderId] = fingerprint;
        }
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

  /// Forgets the checkout of an order paid from its own page, so buying the
  /// same things again makes a new order.
  void orderSettled(String orderId) => _pendingCheckoutKeys.remove(_unpaidOrders.remove(orderId));

  Future<CheckoutResult> _order(
    String fingerprint,
    Future<CheckoutResult> Function(String key) send,
  ) async {
    final key = _pendingCheckoutKeys.putIfAbsent(fingerprint, _newIdempotencyKey);
    try {
      return await send(key);
    } on DioException catch (error) {
      final data = error.response?.data;
      if (data is! Map || data['code'] != 'checkout_closed') rethrow;
      // The earlier order was cancelled or expired and can never be paid:
      // this is a new purchase.
      return await send(_pendingCheckoutKeys[fingerprint] = _newIdempotencyKey());
    }
  }

  Future<void> _pay(PaymentSession payment) async {
    // An earlier attempt was paid but its answer got lost.
    if (payment.status == 'paid') return;
    await ref.read(paymentPresenterProvider).present(payment);
    if (payment.isMock) await _repository.confirmMockPayment(payment.reference);
  }

  String _newIdempotencyKey() {
    final bytes = List<int>.generate(16, (_) => _idempotencyRandom.nextInt(256), growable: false);
    final randomHex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${DateTimeX.nowMicros()}-$randomHex';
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
      _show(await request());
    } catch (_) {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }
}
