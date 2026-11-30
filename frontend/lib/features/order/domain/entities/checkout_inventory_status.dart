final class CheckoutReservationLine {
  const CheckoutReservationLine({
    required this.productId,
    required this.productName,
    required this.variantId,
    required this.quantity,
    required this.status,
    required this.reason,
  });

  factory CheckoutReservationLine.fromJson(Map<String, dynamic> json) {
    return CheckoutReservationLine(
      productId: json['product_id'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      variantId: json['variant_id'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'unavailable',
      reason: json['reason'] as String? ?? '',
    );
  }

  final String productId;
  final String productName;
  final String variantId;
  final int quantity;
  final String status;
  final String reason;
}

final class CheckoutInventoryStatus {
  const CheckoutInventoryStatus({
    required this.checkoutId,
    required this.orderId,
    this.orderIds = const [],
    required this.paymentStatus,
    required this.paymentProvider,
    required this.reservationStatus,
    required this.expiresAt,
    required this.updatedAt,
    required this.reservations,
  });

  factory CheckoutInventoryStatus.fromJson(Map<String, dynamic> json) {
    final reservations = json['reservations'] as List<dynamic>? ?? const [];
    return CheckoutInventoryStatus(
      checkoutId: json['checkout_id'] as String? ?? '',
      orderId: json['order_id'] as String? ?? '',
      orderIds: (json['order_ids'] as List<dynamic>? ?? const [])
          .map((id) => id.toString())
          .toList(growable: false),
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      paymentProvider: json['payment_provider'] as String? ?? '',
      reservationStatus: json['reservation_status'] as String? ?? 'unavailable',
      expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      reservations: reservations
          .map(
            (item) => CheckoutReservationLine.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
    );
  }

  final String checkoutId;
  final String orderId;

  /// Every order of the checkout; cancel and pay-again act on all of them.
  final List<String> orderIds;
  final String paymentStatus;
  final String paymentProvider;
  final String reservationStatus;
  final DateTime? expiresAt;
  final DateTime? updatedAt;
  final List<CheckoutReservationLine> reservations;
}
