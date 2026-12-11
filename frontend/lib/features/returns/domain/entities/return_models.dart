/// What a customer asks for: their money back or the same items again.
enum ReturnKind {
  refund('refund'),
  exchange('exchange');

  const ReturnKind(this.apiValue);

  final String apiValue;

  static ReturnKind fromApi(String? value) =>
      values.firstWhere((kind) => kind.apiValue == value, orElse: () => refund);
}

/// Why the order is being returned; "other" needs a note of 10+ characters.
enum ReturnReason {
  damaged('damaged'),
  wrongItem('wrong_item'),
  notAsDescribed('not_as_described'),
  changedMind('changed_mind'),
  other('other');

  const ReturnReason(this.apiValue);

  final String apiValue;

  static ReturnReason fromApi(String? value) =>
      values.firstWhere((reason) => reason.apiValue == value, orElse: () => other);
}

/// Where a return stands; see the API's ReturnRequest.status.
enum ReturnStatus {
  requested('requested'),
  approved('approved'),
  rejected('rejected'),
  cancelled('cancelled'),
  shippedBack('shipped_back'),
  received('received'),
  refundRequested('refund_requested'),
  replacementShipped('replacement_shipped');

  const ReturnStatus(this.apiValue);

  final String apiValue;

  static ReturnStatus fromApi(String? value) =>
      values.firstWhere((status) => status.apiValue == value, orElse: () => requested);

  /// Closed returns need nobody to act.
  bool get isOpen => switch (this) {
    rejected || cancelled || refundRequested || replacementShipped => false,
    _ => true,
  };
}

/// Return limits the API enforces.
abstract final class ReturnLimits {
  static const noteMaxLength = 500;
  static const otherNoteMinLength = 10;
  static const trackingMaxLength = 100;

  /// How long after delivery an order can be returned.
  static const window = Duration(days: 14);
}

/// A customer's request to return a whole delivered order.
class ReturnRequestModel {
  const ReturnRequestModel({
    required this.id,
    required this.orderId,
    required this.shopName,
    required this.customerName,
    required this.kind,
    required this.reason,
    required this.note,
    required this.status,
    required this.sellerNote,
    required this.returnCarrier,
    required this.returnTracking,
    required this.replacementCarrier,
    required this.replacementTracking,
    required this.orderTotalSatang,
    required this.createdAt,
    this.restockedAt,
  });

  final String id;
  final String orderId;
  final String shopName;
  final String customerName;
  final ReturnKind kind;
  final ReturnReason reason;
  final String note;
  final ReturnStatus status;

  /// The shop's return instructions when approved, or why it rejected.
  final String sellerNote;
  final String returnCarrier;
  final String returnTracking;
  final String replacementCarrier;
  final String replacementTracking;
  final int orderTotalSatang;
  final DateTime? createdAt;

  /// When the shop put this received refund return back into stock.
  final DateTime? restockedAt;

  /// The shop can still put the items back: a received refund return.
  bool get canRestock =>
      kind == ReturnKind.refund && status == ReturnStatus.refundRequested && restockedAt == null;

  factory ReturnRequestModel.fromJson(Map<String, dynamic> json) => ReturnRequestModel(
    id: json['id'] as String? ?? '',
    orderId: json['order_id'] as String? ?? '',
    shopName: json['shop_name'] as String? ?? '',
    customerName: json['customer_name'] as String? ?? '',
    kind: ReturnKind.fromApi(json['kind'] as String?),
    reason: ReturnReason.fromApi(json['reason'] as String?),
    note: json['note'] as String? ?? '',
    status: ReturnStatus.fromApi(json['status'] as String?),
    sellerNote: json['seller_note'] as String? ?? '',
    returnCarrier: json['return_carrier'] as String? ?? '',
    returnTracking: json['return_tracking'] as String? ?? '',
    replacementCarrier: json['replacement_carrier'] as String? ?? '',
    replacementTracking: json['replacement_tracking'] as String? ?? '',
    orderTotalSatang: (json['order_total_satang'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal(),
    restockedAt: DateTime.tryParse(json['restocked_at'] as String? ?? '')?.toLocal(),
  );
}

/// The customer's request before it is sent.
class ReturnDraft {
  const ReturnDraft({required this.kind, required this.reason, this.note = ''});

  final ReturnKind kind;
  final ReturnReason reason;
  final String note;

  /// The API's rules: a note of at most 500 characters, 10+ for "other".
  bool get valid {
    final length = note.trim().runes.length;
    if (length > ReturnLimits.noteMaxLength) return false;
    return reason != ReturnReason.other || length >= ReturnLimits.otherNoteMinLength;
  }
}

/// A parcel the customer sends back or the shop sends as a replacement.
class ReturnParcel {
  const ReturnParcel({required this.carrier, required this.tracking});

  final String carrier;
  final String tracking;
}
