import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';

class CheckoutResult {
  const CheckoutResult({
    required this.checkoutId,
    required this.orderIds,
    required this.ordersCreated,
    required this.payment,
    this.cart,
  });

  final String checkoutId;
  final List<String> orderIds;
  final int ordersCreated;
  final CartModel? cart;
  final PaymentSession payment;

  factory CheckoutResult.fromJson(Map<String, dynamic> json) {
    final cartJson = json['cart'];
    final paymentJson = json['payment'] as Map<String, dynamic>;
    final orderIds = (json['order_ids'] as List<dynamic>? ?? const [])
        .map((id) => id.toString())
        .toList(growable: false);
    return CheckoutResult(
      checkoutId: json['checkout_id']?.toString() ?? paymentJson['reference']?.toString() ?? '',
      orderIds: orderIds,
      ordersCreated: json['orders_created'] as int? ?? orderIds.length,
      cart: cartJson is Map<String, dynamic> ? CartModel.fromJson(cartJson) : null,
      payment: PaymentSession.fromJson(paymentJson),
    );
  }
}

/// A checkout exists on the server, but its client-side payment did not finish.
class CheckoutAttemptException implements Exception {
  const CheckoutAttemptException({
    required this.cause,
    required this.result,
  });

  final Object cause;
  final CheckoutResult result;

  @override
  String toString() => cause.toString();
}
