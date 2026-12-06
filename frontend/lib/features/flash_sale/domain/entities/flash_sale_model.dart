/// A flash sale as its seller (or an admin) manages it.
class FlashSaleModel {
  const FlashSaleModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.discountPercent,
    required this.quantityLimit,
    required this.remainingUnits,
    required this.perCustomerLimit,
    required this.startsAt,
    required this.endsAt,
    required this.status,
  });

  final String id;
  final String productId;
  final String productName;
  final int discountPercent;
  final int quantityLimit;
  final int remainingUnits;
  final int perCustomerLimit;
  final DateTime startsAt;
  final DateTime endsAt;

  /// scheduled, active, sold_out, ended or cancelled.
  final String status;

  int get soldUnits => quantityLimit - remainingUnits;

  /// Scheduled and running sales can still be cancelled.
  bool get canCancel => status == 'scheduled' || status == 'active' || status == 'sold_out';

  factory FlashSaleModel.fromJson(Map<String, dynamic> json) => FlashSaleModel(
        id: json['id'] as String? ?? '',
        productId: json['product_id'] as String? ?? '',
        productName: json['product_name'] as String? ?? '',
        discountPercent: (json['discount_percent'] as num? ?? 0).toInt(),
        quantityLimit: (json['quantity_limit'] as num? ?? 0).toInt(),
        remainingUnits: (json['remaining_units'] as num? ?? 0).toInt(),
        perCustomerLimit: (json['per_customer_limit'] as num? ?? 0).toInt(),
        startsAt: DateTime.parse(json['starts_at'] as String),
        endsAt: DateTime.parse(json['ends_at'] as String),
        status: json['status'] as String? ?? 'scheduled',
      );
}

/// What a seller fills in to schedule a sale.
class FlashSaleDraft {
  const FlashSaleDraft({
    required this.productId,
    required this.discountPercent,
    required this.quantityLimit,
    required this.perCustomerLimit,
    required this.startsAt,
    required this.duration,
  });

  final String productId;
  final int discountPercent;
  final int quantityLimit;
  final int perCustomerLimit;
  final DateTime startsAt;
  final Duration duration;

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'discount_percent': discountPercent,
        'quantity_limit': quantityLimit,
        'per_customer_limit': perCustomerLimit,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': startsAt.add(duration).toUtc().toIso8601String(),
      };
}
