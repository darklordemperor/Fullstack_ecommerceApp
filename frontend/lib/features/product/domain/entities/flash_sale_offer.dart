import 'package:ecommerce_frontend/core/extensions/num_extensions.dart';

/// A product's running flash sale, as the API attaches it to products.
class FlashSaleOffer {
  const FlashSaleOffer({
    required this.id,
    required this.discountPercent,
    required this.salePrice,
    required this.remainingUnits,
    required this.quantityLimit,
    required this.perCustomerLimit,
    required this.endsAt,
  });

  final String id;
  final int discountPercent;

  /// Sale price of the product's base price, in baht.
  final double salePrice;
  final int remainingUnits;
  final int quantityLimit;
  final int perCustomerLimit;
  final DateTime endsAt;

  /// Share of the sale units already sold, for the progress bar.
  double get soldShare =>
      quantityLimit <= 0 ? 0 : ((quantityLimit - remainingUnits) / quantityLimit).clamped(0, 1);

  /// The sale price of [regularPrice] baht, rounded half up to the satang
  /// exactly like the server: (satang * (100 - percent) + 50) ~/ 100.
  double priceFor(double regularPrice) {
    final satang = (regularPrice * 100).round();
    return ((satang * (100 - discountPercent) + 50) ~/ 100) / 100;
  }

  static FlashSaleOffer? fromJson(Object? json) {
    if (json is! Map) return null;
    final map = Map<String, dynamic>.from(json);
    final endsAt = DateTime.tryParse(map['ends_at'] as String? ?? '');
    final id = map['id'] as String? ?? '';
    if (endsAt == null || id.isEmpty) return null;
    return FlashSaleOffer(
      id: id,
      discountPercent: (map['discount_percent'] as num? ?? 0).toInt(),
      salePrice: (map['sale_price_satang'] as num? ?? 0) / 100,
      remainingUnits: (map['remaining_units'] as num? ?? 0).toInt(),
      quantityLimit: (map['quantity_limit'] as num? ?? 0).toInt(),
      perCustomerLimit: (map['per_customer_limit'] as num? ?? 1).toInt(),
      endsAt: endsAt,
    );
  }
}
