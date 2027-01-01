import 'package:ecommerce_frontend/features/order/domain/entities/delivery_window.dart';

/// Delivery charge one shop's order would carry at checkout.
final class SellerShippingQuote {
  const SellerShippingQuote({
    required this.sellerId,
    required this.sellerName,
    required this.subtotalSatang,
    required this.shippingSatang,
    required this.freeShippingMinSatang,
    this.holidayUntil,
    this.deliveryWindow,
  });

  factory SellerShippingQuote.fromJson(Map<String, dynamic> json) => SellerShippingQuote(
    sellerId: json['seller_id'] as String? ?? '',
    sellerName: json['seller_name'] as String? ?? '',
    subtotalSatang: (json['subtotal_satang'] as num? ?? 0).toInt(),
    shippingSatang: (json['shipping_satang'] as num? ?? 0).toInt(),
    freeShippingMinSatang: (json['free_shipping_min_satang'] as num? ?? 0).toInt(),
    holidayUntil: json['holiday_until'] as String?,
    deliveryWindow: .fromJson(json),
  );

  final String sellerId;
  final String sellerName;
  final int subtotalSatang;
  final int shippingSatang;

  /// 0 when the shop has no free-shipping threshold.
  final int freeShippingMinSatang;

  /// The day the shop takes orders again (`YYYY-MM-DD`); null while it is open.
  final String? holidayUntil;

  /// When an order placed today should arrive; null if the shop did not say.
  final DeliveryWindow? deliveryWindow;
}

/// Delivery charges for a prospective checkout, one entry per shop.
final class ShippingQuote {
  const ShippingQuote({
    required this.sellers,
    required this.shippingSatang,
    this.bundleDiscountSatang = 0,
  });

  factory ShippingQuote.fromJson(Map<String, dynamic> json) => ShippingQuote(
    sellers: (json['sellers'] as List<dynamic>? ?? const [])
        .map((item) => SellerShippingQuote.fromJson(.from(item as Map)))
        .toList(growable: false),
    shippingSatang: (json['shipping_satang'] as num? ?? 0).toInt(),
    bundleDiscountSatang: (json['bundle_discount_satang'] as num? ?? 0).toInt(),
  );

  final List<SellerShippingQuote> sellers;
  final int shippingSatang;

  /// What the shops' bundles take off the products.
  final int bundleDiscountSatang;

  /// Shops that take no orders now: their products block the checkout.
  List<SellerShippingQuote> get closedShops => [
    for (final shop in sellers)
      if (shop.holidayUntil != null) shop,
  ];
}

/// One checkout line for quoting.
typedef ShippingQuoteLine = ({String productId, String variantId, int quantity});

/// A stable key for a set of lines, so equal selections share one quote.
String shippingQuoteKey(Iterable<ShippingQuoteLine> lines) =>
    lines.map((line) => '${line.productId}:${line.variantId}:${line.quantity}').join('|');

/// Reads the lines back from [shippingQuoteKey].
List<ShippingQuoteLine> shippingQuoteLines(String key) => key.isEmpty
    ? const []
    : key
          .split('|')
          .map((part) {
            final fields = part.split(':');
            return (productId: fields[0], variantId: fields[1], quantity: int.parse(fields[2]));
          })
          .toList(growable: false);
