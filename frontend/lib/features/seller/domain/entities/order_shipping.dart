import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';

/// A paid order that waits for its parcel.
class OrderToShip {
  const OrderToShip({required this.id, required this.recipient, required this.products});

  factory OrderToShip.fromJson(Map<String, dynamic> json) => OrderToShip(
    id: json['order_id'] as String? ?? '',
    recipient: json['recipient'] as String? ?? '',
    products: json['products'] as String? ?? '',
  );

  final String id;
  final String recipient;
  final String products;
}

/// The parcel of one order.
class ShipParcel {
  const ShipParcel({required this.orderId, required this.carrier, required this.trackingNumber});

  final String orderId;
  final String carrier;
  final String trackingNumber;

  Map<String, dynamic> toJson() => {
    'order_id': orderId,
    'carrier': carrier,
    'tracking_number': trackingNumber,
  };
}

/// An order that can be shipped, or was.
class ShippedOrder {
  const ShippedOrder({
    required this.orderId,
    required this.recipient,
    required this.carrier,
    required this.trackingNumber,
  });

  factory ShippedOrder.fromJson(Map<String, dynamic> json) => ShippedOrder(
    orderId: json['order_id'] as String? ?? '',
    recipient: json['recipient'] as String? ?? '',
    carrier: json['carrier'] as String? ?? '',
    trackingNumber: json['tracking_number'] as String? ?? '',
  );

  final String orderId;
  final String recipient;
  final String carrier;
  final String trackingNumber;
}

/// What a list of parcels would ship ([checkedOnly]) or has shipped.
class ShipOrdersResult {
  const ShipOrdersResult({
    required this.checkedOnly,
    required this.shipped,
    required this.orders,
    required this.errors,
  });

  factory ShipOrdersResult.fromJson(Map<String, dynamic> json) => ShipOrdersResult(
    checkedOnly: json['dry_run'] as bool? ?? false,
    shipped: (json['shipped'] as num? ?? 0).toInt(),
    orders: [
      for (final order in json['orders'] as List<dynamic>? ?? const <dynamic>[])
        .fromJson(.from(order as Map)),
    ],
    errors: [
      for (final error in json['errors'] as List<dynamic>? ?? const <dynamic>[])
        .fromJson(.from(error as Map)),
    ],
  );

  final bool checkedOnly;
  final int shipped;
  final List<ShippedOrder> orders;
  final List<ProductImportError> errors;

  /// How many orders were refused; one can have several refused cells.
  int get refusedRows => {for (final error in errors) error.row}.length;
}
