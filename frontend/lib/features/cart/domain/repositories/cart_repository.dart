import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';

/// Domain contract for cart data access. The cart view model depends on this
/// abstraction, not on the Dio-backed implementation, so it can be faked in
/// tests and the data source swapped without touching the optimistic-update
/// logic that lives in the notifier.
abstract interface class CartRepository {
  Future<CartModel> get();
  Future<CartModel> add(String productId, int quantity, {String? variantId});

  /// Puts a past order's products back into the cart at today's prices.
  Future<BuyAgainResult> buyAgain(String orderId);
  Future<CartModel> update(String productId, int quantity, {String? variantId});
  Future<CartModel> remove(String productId, {String? variantId});
  Future<CartModel> clear();

  /// Moves a cart line to the saved list.
  Future<CartModel> saveForLater(CartLineSelection line);

  /// Puts a saved line back, with as many units as the stock allows.
  Future<CartModel> moveToCart(CartLineSelection line);
  Future<CartModel> removeSaved(CartLineSelection line);
  Future<CheckoutResult> checkout(
    List<CartLineSelection> lines,
    String idempotencyKey, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
    int points = 0,
  });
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
  });
  Future<void> confirmMockPayment(String reference);
}
