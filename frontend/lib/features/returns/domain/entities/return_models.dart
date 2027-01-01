import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';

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
  static const maxPhotos = 3;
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
    this.items = const [],
    this.partial = false,
    this.refundSatang = 0,
    this.photos = const [],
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

  /// The returned lines; [partial] when they are not the whole order.
  final List<ReturnItemModel> items;
  final bool partial;

  /// "2 × Lamp (White), 1 × Mug"
  String get itemsLabel => items.map((item) => item.label).join(', ');

  /// What a refund return pays back.
  final int refundSatang;

  /// What is wrong, as the customer photographed it.
  final List<ReviewPhotoModel> photos;

  bool get takesPhotos => status == .requested && photos.length < ReturnLimits.maxPhotos;

  /// The shop can still put the items back: a received refund return.
  bool get canRestock => kind == .refund && status == .refundRequested && restockedAt == null;

  factory ReturnRequestModel.fromJson(Map<String, dynamic> json) => ReturnRequestModel(
    id: json['id'] as String? ?? '',
    orderId: json['order_id'] as String? ?? '',
    shopName: json['shop_name'] as String? ?? '',
    customerName: json['customer_name'] as String? ?? '',
    kind: .fromApi(json['kind'] as String?),
    reason: .fromApi(json['reason'] as String?),
    note: json['note'] as String? ?? '',
    status: .fromApi(json['status'] as String?),
    sellerNote: json['seller_note'] as String? ?? '',
    returnCarrier: json['return_carrier'] as String? ?? '',
    returnTracking: json['return_tracking'] as String? ?? '',
    replacementCarrier: json['replacement_carrier'] as String? ?? '',
    replacementTracking: json['replacement_tracking'] as String? ?? '',
    orderTotalSatang: (json['order_total_satang'] as num?)?.toInt() ?? 0,
    createdAt: .tryParse(json['created_at'] as String? ?? '')?.toLocal(),
    restockedAt: .tryParse(json['restocked_at'] as String? ?? '')?.toLocal(),
    items: [
      for (final item in json['items'] as List<Object?>? ?? const [])
        if (item is Map<String, dynamic>) ReturnItemModel.fromJson(item),
    ],
    partial: json['partial'] as bool? ?? false,
    refundSatang: (json['refund_satang'] as num?)?.toInt() ?? 0,
    photos: [
      for (final photo in json['photos'] as List<Object?>? ?? const [])
        if (photo is Map<String, dynamic>) ReviewPhotoModel.fromJson(photo),
    ],
  );
}

/// A returned order line, or some of its units.
class ReturnItemModel {
  const ReturnItemModel({
    required this.name,
    required this.quantity,
    this.variantName = '',
    this.priceSatang = 0,
  });

  final String name;
  final String variantName;
  final int quantity;
  final int priceSatang;

  factory ReturnItemModel.fromJson(Map<String, dynamic> json) => ReturnItemModel(
    name: json['name'] as String? ?? '',
    variantName: json['variant_name'] as String? ?? '',
    quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    priceSatang: (json['price_satang'] as num?)?.toInt() ?? 0,
  );

  /// "2 × Lamp (White)"
  String get label => '$quantity × $name${variantName.isEmpty ? '' : ' ($variantName)'}';
}

/// One order line, and how many of its units, picked for a return.
class ReturnItemChoice {
  const ReturnItemChoice({required this.productId, required this.quantity, this.variantId = ''});

  final String productId;
  final String variantId;
  final int quantity;

  Map<String, Object> toJson() => {
    'product_id': productId,
    'variant_id': variantId,
    'quantity': quantity,
  };
}

/// The customer's request before it is sent. Empty [items] is the whole order.
class ReturnDraft {
  const ReturnDraft({
    required this.kind,
    required this.reason,
    this.note = '',
    this.items = const [],
  });

  final ReturnKind kind;
  final ReturnReason reason;
  final String note;
  final List<ReturnItemChoice> items;

  /// The API's rules: a note of at most 500 characters, 10+ for "other".
  bool get valid {
    final length = note.trim().runes.length;
    if (length > ReturnLimits.noteMaxLength) return false;
    return reason != .other || length >= ReturnLimits.otherNoteMinLength;
  }
}

/// A parcel the customer sends back or the shop sends as a replacement.
class ReturnParcel {
  const ReturnParcel({required this.carrier, required this.tracking});

  final String carrier;
  final String tracking;
}
