/// About how long a product, or one of its variants, lasts at the pace it sold
/// lately.
class StockForecastModel {
  const StockForecastModel({
    required this.productId,
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.stock,
    required this.unitsSold,
    required this.soldInDays,
    required this.daysLeft,
  });

  final String productId;

  /// Empty for a product without variants, like its name.
  final String variantId;
  final String productName;
  final String variantName;
  final int stock;

  /// Units paid for in the last [soldInDays] days.
  final int unitsSold;
  final int soldInDays;
  final int daysLeft;

  /// Less than a week is little time to get new stock.
  bool get isUrgent => daysLeft < 7;

  factory StockForecastModel.fromJson(Map<String, dynamic> json) => StockForecastModel(
    productId: json['product_id'] as String? ?? '',
    variantId: json['variant_id'] as String? ?? '',
    productName: json['product_name'] as String? ?? '',
    variantName: json['variant_name'] as String? ?? '',
    stock: (json['stock'] as num? ?? 0).toInt(),
    unitsSold: (json['units_sold'] as num? ?? 0).toInt(),
    soldInDays: (json['sold_in_days'] as num? ?? 0).toInt(),
    daysLeft: (json['days_left'] as num? ?? 0).toInt(),
  );
}
