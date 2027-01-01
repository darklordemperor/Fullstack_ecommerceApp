import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';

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

/// Units of one product sent back for one reason (the API's reason value).
class SellerReturnReasonModel {
  const SellerReturnReasonModel({required this.reason, required this.units});

  final String reason;
  final int units;

  factory SellerReturnReasonModel.fromJson(Map<String, dynamic> json) => SellerReturnReasonModel(
    reason: json['reason'] as String? ?? '',
    units: (json['units'] as num? ?? 0).toInt(),
  );
}

/// One product's returns in the analytics window: of the units bought in it,
/// how many came back, and why (most units first).
class SellerProductReturnsModel {
  const SellerProductReturnsModel({
    required this.productId,
    required this.name,
    required this.unitsSold,
    required this.unitsReturned,
    required this.returnRateBps,
    required this.reasons,
  });

  final String productId;
  final String name;
  final int unitsSold;
  final int unitsReturned;

  /// Returned units per 10,000 sold; 0 when none were sold in the window.
  final int returnRateBps;
  final List<SellerReturnReasonModel> reasons;

  factory SellerProductReturnsModel.fromJson(Map<String, dynamic> json) =>
      SellerProductReturnsModel(
        productId: json['product_id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        unitsSold: (json['units_sold'] as num? ?? 0).toInt(),
        unitsReturned: (json['units_returned'] as num? ?? 0).toInt(),
        returnRateBps: (json['return_rate_bps'] as num? ?? 0).toInt(),
        reasons: (json['reasons'] as List<dynamic>? ?? const <dynamic>[])
            .map((item) => SellerReturnReasonModel.fromJson(.from(item as Map)))
            .toList(growable: false),
      );
}

/// How many orders were cancelled before payment for one reason.
class SellerCancelReasonModel {
  const SellerCancelReasonModel({required this.reason, required this.orders});

  final OrderCancelReason reason;
  final int orders;

  factory SellerCancelReasonModel.fromJson(Map<String, dynamic> json) => SellerCancelReasonModel(
    reason: .fromApi(json['reason']) ?? .notGiven,
    orders: (json['orders'] as num? ?? 0).toInt(),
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
    this.unitsReturned = 0,
    this.returnProducts = const [],
    this.cancelReasons = const [],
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

  /// Units sent back from orders paid in the window (older APIs omit it).
  final int unitsReturned;

  /// The most returned products first.
  final List<SellerProductReturnsModel> returnProducts;

  /// The most common first (older APIs omit it).
  final List<SellerCancelReasonModel> cancelReasons;

  factory SellerAnalyticsModel.fromJson(Map<String, dynamic> json) => SellerAnalyticsModel(
    from: .tryParse(json['from'] as String? ?? ''),
    to: .tryParse(json['to'] as String? ?? ''),
    totalProducts: (json['total_products'] as num? ?? 0).toInt(),
    lowStockProducts: (json['low_stock_products'] as num? ?? 0).toInt(),
    paidOrders: (json['paid_orders'] as num? ?? 0).toInt(),
    unitsSold: (json['units_sold'] as num? ?? 0).toInt(),
    revenueSatang: (json['revenue_satang'] as num? ?? 0).toInt(),
    averageOrderSatang: (json['average_order_satang'] as num? ?? 0).toInt(),
    daily: (json['daily'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => SellerDailyMetricModel.fromJson(.from(item as Map)))
        .toList(growable: false),
    topProducts: (json['top_products'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => SellerProductMetricModel.fromJson(.from(item as Map)))
        .toList(growable: false),
    unitsReturned: (json['units_returned'] as num? ?? 0).toInt(),
    returnProducts: (json['return_products'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => SellerProductReturnsModel.fromJson(.from(item as Map)))
        .toList(growable: false),
    cancelReasons: (json['cancel_reasons'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => SellerCancelReasonModel.fromJson(.from(item as Map)))
        .toList(growable: false),
  );
}
