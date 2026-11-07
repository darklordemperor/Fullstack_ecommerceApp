class SellerCouponModel {
  const SellerCouponModel({
    required this.id,
    required this.code,
    required this.description,
    required this.status,
    required this.discountType,
    required this.discountValue,
    required this.minSpendSatang,
    required this.maxUses,
    required this.usedCount,
    required this.endsAt,
  });

  final String id;
  final String code;
  final String description;
  final String status;
  final String discountType;
  final int discountValue;
  final int minSpendSatang;
  final int maxUses;
  final int usedCount;
  final DateTime? endsAt;

  bool get canPause => status == 'active' || status == 'scheduled';
  bool get canActivate => status == 'draft' || status == 'paused';

  factory SellerCouponModel.fromJson(Map<String, dynamic> json) => SellerCouponModel(
        id: json['id'] as String? ?? '',
        code: json['code'] as String? ?? '',
        description: json['description'] as String? ?? '',
        status: json['status'] as String? ?? 'draft',
        discountType: json['discount_type'] as String? ?? 'percent',
        discountValue: (json['discount_value'] as num? ?? 0).toInt(),
        minSpendSatang: (json['min_spend_satang'] as num? ?? 0).toInt(),
        maxUses: (json['max_uses'] as num? ?? 0).toInt(),
        usedCount: (json['used_count'] as num? ?? 0).toInt(),
        endsAt: DateTime.tryParse(json['ends_at'] as String? ?? ''),
      );
}

class SellerCouponDraft {
  const SellerCouponDraft({
    required this.code,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.minSpendSatang,
    required this.maxUses,
    required this.startsAt,
    required this.endsAt,
    this.visibility = 'public',
  });

  final String code;
  final String description;
  final String discountType;
  final int discountValue;
  final int minSpendSatang;
  final int maxUses;
  final DateTime startsAt;
  final DateTime endsAt;
  final String visibility;

  Map<String, dynamic> toJson() => {
        'code': code.trim().toUpperCase(),
        'description': description.trim(),
        'coupon_type': 'shop',
        'scope_type': 'all',
        'visibility': visibility,
        'discount_type': discountType,
        'discount_value': discountValue,
        'max_discount_satang': 0,
        'min_spend_satang': minSpendSatang,
        'max_uses': maxUses,
        'per_user_limit': 1,
        'budget_satang': 0,
        'active': true,
        'starts_at': startsAt.toUtc().toIso8601String(),
        'ends_at': endsAt.toUtc().toIso8601String(),
      };
}
