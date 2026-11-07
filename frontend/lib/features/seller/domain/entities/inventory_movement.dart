final class InventoryMovement {
  const InventoryMovement({
    required this.id,
    required this.checkoutId,
    required this.productId,
    required this.productName,
    required this.variantId,
    required this.quantity,
    required this.delta,
    required this.type,
    required this.reason,
    required this.createdAt,
  });

  factory InventoryMovement.fromJson(Map<String, dynamic> json) {
    return InventoryMovement(
      id: json['id'] as String? ?? '',
      checkoutId: json['checkout_id'] as String? ?? '',
      productId: json['product_id'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      variantId: json['variant_id'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      delta: (json['delta'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final String id;
  final String checkoutId;
  final String productId;
  final String productName;
  final String variantId;
  final int quantity;
  final int delta;
  final String type;
  final String reason;
  final DateTime? createdAt;
}

final class InventoryMovementPage {
  const InventoryMovementPage({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  factory InventoryMovementPage.fromJson(Map<String, dynamic> json) {
    final items = json['items'] as List<dynamic>? ?? const [];
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};
    return InventoryMovementPage(
      items: items
          .map(
            (item) => InventoryMovement.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
      page: (meta['page'] as num?)?.toInt() ?? 1,
      limit: (meta['limit'] as num?)?.toInt() ?? 50,
      total: (meta['total'] as num?)?.toInt() ?? 0,
      totalPages: (meta['total_pages'] as num?)?.toInt() ?? 0,
    );
  }

  final List<InventoryMovement> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
}
