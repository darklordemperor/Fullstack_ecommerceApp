class SellerDailyMetricModel {
  const SellerDailyMetricModel({
    required this.date,
    required this.orders,
    required this.revenueSatang,
  });

  final String date;
  final int orders;
  final int revenueSatang;

  factory SellerDailyMetricModel.fromJson(Map<String, dynamic> json) => SellerDailyMetricModel(
        date: json['date'] as String? ?? '',
        orders: (json['orders'] as num? ?? 0).toInt(),
        revenueSatang: (json['revenue_satang'] as num? ?? 0).toInt(),
      );
}

class SellerProductMetricModel {
  const SellerProductMetricModel({
    required this.productId,
    required this.name,
    required this.unitsSold,
    required this.salesSatang,
  });

  final String productId;
  final String name;
  final int unitsSold;
  final int salesSatang;

  factory SellerProductMetricModel.fromJson(Map<String, dynamic> json) => SellerProductMetricModel(
        productId: json['product_id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        unitsSold: (json['units_sold'] as num? ?? 0).toInt(),
        salesSatang: (json['sales_satang'] as num? ?? 0).toInt(),
      );
}

class SellerAnalyticsModel {
  const SellerAnalyticsModel({
    required this.from,
    required this.to,
    required this.totalProducts,
    required this.lowStockProducts,
    required this.paidOrders,
    required this.unitsSold,
    required this.revenueSatang,
    required this.averageOrderSatang,
    required this.daily,
    required this.topProducts,
  });

  final DateTime? from;
  final DateTime? to;
  final int totalProducts;
  final int lowStockProducts;
  final int paidOrders;
  final int unitsSold;
  final int revenueSatang;
  final int averageOrderSatang;
  final List<SellerDailyMetricModel> daily;
  final List<SellerProductMetricModel> topProducts;

  factory SellerAnalyticsModel.fromJson(Map<String, dynamic> json) => SellerAnalyticsModel(
        from: DateTime.tryParse(json['from'] as String? ?? ''),
        to: DateTime.tryParse(json['to'] as String? ?? ''),
        totalProducts: (json['total_products'] as num? ?? 0).toInt(),
        lowStockProducts: (json['low_stock_products'] as num? ?? 0).toInt(),
        paidOrders: (json['paid_orders'] as num? ?? 0).toInt(),
        unitsSold: (json['units_sold'] as num? ?? 0).toInt(),
        revenueSatang: (json['revenue_satang'] as num? ?? 0).toInt(),
        averageOrderSatang: (json['average_order_satang'] as num? ?? 0).toInt(),
        daily: (json['daily'] as List<dynamic>? ?? const <dynamic>[])
            .map(
              (item) => SellerDailyMetricModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(growable: false),
        topProducts: (json['top_products'] as List<dynamic>? ?? const <dynamic>[])
            .map(
              (item) => SellerProductMetricModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(growable: false),
      );
}
