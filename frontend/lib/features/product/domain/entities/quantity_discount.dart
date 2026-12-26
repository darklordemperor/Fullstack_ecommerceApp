/// A percentage off every unit when a customer takes at least [minQuantity] of
/// one product and option.
class QuantityDiscount {
  const QuantityDiscount({required this.minQuantity, required this.discountPercent});

  final int minQuantity;
  final int discountPercent;

  /// The price of one unit of [regularPrice] baht, rounded half up to the
  /// satang exactly like the server.
  double priceFor(double regularPrice) {
    final satang = (regularPrice * 100).round();
    return ((satang * (100 - discountPercent) + 50) ~/ 100) / 100;
  }

  static QuantityDiscount? fromJson(Object? json) {
    if (json is! Map) return null;
    final minQuantity = (json['min_quantity'] as num? ?? 0).toInt();
    final percent = (json['discount_percent'] as num? ?? 0).toInt();
    if (minQuantity < 2 || percent < 1) return null;
    return QuantityDiscount(minQuantity: minQuantity, discountPercent: percent);
  }

  Map<String, dynamic> toJson() => {
    'min_quantity': minQuantity,
    'discount_percent': discountPercent,
  };
}
