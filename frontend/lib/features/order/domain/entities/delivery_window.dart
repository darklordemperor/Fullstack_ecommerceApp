/// The first and last day an order should arrive, as the API worked them out.
final class DeliveryWindow {
  const DeliveryWindow({required this.from, required this.until});

  final DateTime from;
  final DateTime until;

  /// Null when the shop did not say how long it takes.
  static DeliveryWindow? fromJson(Map<String, dynamic> json) {
    final from = DateTime.tryParse(json['estimated_delivery_from'] as String? ?? '');
    final until = DateTime.tryParse(json['estimated_delivery_until'] as String? ?? '');
    if (from == null || until == null) return null;
    return DeliveryWindow(from: from, until: until);
  }
}
