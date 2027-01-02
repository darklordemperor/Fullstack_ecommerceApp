import 'package:ecommerce_frontend/features/order/domain/entities/delivery_window.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/parcel_event.dart';

class OrderItemModel {
  const OrderItemModel({
    required this.name,
    required this.quantity,
    required this.priceSatang,
    required this.image,
    this.variantName = '',
    this.variantSku = '',
    this.productId = '',
    this.variantId = '',
    this.bundleDiscountSatang = 0,
  });

  final String name;
  final int quantity;
  final int priceSatang;
  final String image;
  final String variantName;
  final String variantSku;

  /// Identify the line when choosing what to return.
  final String productId;
  final String variantId;

  /// What bundles took off the whole line.
  final int bundleDiscountSatang;

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      name: json['name'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      priceSatang: json['price_satang'] as int? ?? (((json['price'] as num?) ?? 0) * 100).round(),
      image: json['image'] as String? ?? '',
      variantName: json['variant_name'] as String? ?? '',
      variantSku: json['variant_sku'] as String? ?? '',
      productId: json['product_id'] as String? ?? '',
      variantId: json['variant_id'] as String? ?? '',
      bundleDiscountSatang: json['bundle_discount_satang'] as int? ?? 0,
    );
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.customerName,
    this.sellerId = '',
    this.sellerName = '',
    required this.items,
    required this.totalSatang,
    this.subtotalSatang = 0,
    this.discountSatang = 0,
    this.pointsDiscountSatang = 0,
    this.shippingCostSatang = 0,
    this.couponCode = '',
    required this.status,
    required this.paymentStatus,
    required this.deliveryAddress,
    this.shippingRecipient = '',
    this.shippingPhone = '',
    required this.shippingMethod,
    required this.createdAt,
    this.trackingCarrier,
    this.trackingNumber,
    this.customerNote = '',
    this.deliveryWindow,
    this.shipBy,
    this.parcelEvents = const [],
    this.paidAt,
    this.processingAt,
    this.shippedAt,
    this.deliveredAt,
    this.cancelledAt,
    this.cancelReason,
    this.splitFrom = '',
    this.refundedAt,
    this.refundedSatang = 0,
  });

  final String id;
  final String customerName;
  final String sellerId;
  final String sellerName;
  final List<OrderItemModel> items;
  final int totalSatang;
  final int subtotalSatang;
  final int discountSatang;

  /// The part of [discountSatang] paid with loyalty points.
  final int pointsDiscountSatang;

  /// The shop's delivery fee, included in [totalSatang].
  final int shippingCostSatang;
  final String couponCode;
  final String status;
  final String paymentStatus;

  /// A receipt exists once payment succeeded, also after a refund.
  bool get hasReceipt => paymentStatus == 'paid' || paymentStatus == 'refunded';
  final String deliveryAddress;

  /// Recipient and phone from the order's `shipping_address` snapshot.
  /// Empty for orders placed before the address book existed.
  final String shippingRecipient;
  final String shippingPhone;
  final String shippingMethod;
  final String? trackingCarrier;
  final String? trackingNumber;

  /// What the customer wrote to the shop at checkout; empty without a note.
  final String customerNote;

  /// What the customer was told at checkout.
  final DeliveryWindow? deliveryWindow;

  /// The day the shop should hand the parcel over to keep that promise.
  final DateTime? shipBy;

  /// That day, while the shop still has to ship the order.
  DateTime? get shipByToShow => status == 'paid' || status == 'processing' ? shipBy : null;

  /// Steps of an automatically followed parcel, oldest first.
  final List<ParcelEvent> parcelEvents;
  final DateTime createdAt;

  /// Status times for the timeline; null when not reached or when the order
  /// predates their recording.
  final DateTime? paidAt;
  final DateTime? processingAt;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;

  /// Null when nobody gave one.
  final OrderCancelReason? cancelReason;

  /// The order these lines were bought in, when its shop cancelled only them.
  final String splitFrom;
  final DateTime? refundedAt;

  /// What a partial refund paid back; the order stays delivered.
  final int refundedSatang;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final shipping = json['shipping_address'] is Map
        ? Map<String, dynamic>.from(json['shipping_address'] as Map)
        : const <String, Object?>{};
    return OrderModel(
      id: json['id'] as String,
      customerName: json['customer_name'] as String? ?? '',
      sellerId: json['seller_id'] as String? ?? '',
      sellerName: json['seller_name'] as String? ?? '',
      items: rawItems
          .map((item) => OrderItemModel.fromJson(.from(item as Map)))
          .toList(growable: false),
      totalSatang: json['total_satang'] as int? ?? (((json['total'] as num?) ?? 0) * 100).round(),
      subtotalSatang: json['subtotal_satang'] as int? ?? 0,
      discountSatang: json['discount_satang'] as int? ?? 0,
      pointsDiscountSatang: json['points_discount_satang'] as int? ?? 0,
      shippingCostSatang: (json['shipping_cost_satang'] as num? ?? 0).toInt(),
      couponCode: json['coupon_code'] as String? ?? '',
      status: json['status'] as String? ?? 'pending_payment',
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      deliveryAddress: json['delivery_address'] as String? ?? '',
      shippingRecipient: shipping['recipient_name'] as String? ?? '',
      shippingPhone: shipping['phone'] as String? ?? '',
      shippingMethod: json['shipping_method'] as String? ?? 'standard',
      trackingCarrier: json['tracking_carrier'] as String?,
      trackingNumber: json['tracking_number'] as String?,
      customerNote: json['customer_note'] as String? ?? '',
      deliveryWindow: .fromJson(json),
      shipBy: .tryParse(json['ship_by'] as String? ?? ''),
      parcelEvents: ParcelEvent.listFrom(json['parcel_events']),
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ?? .fromMillisecondsSinceEpoch(0),
      paidAt: _time(json['paid_at']),
      processingAt: _time(json['processing_at']),
      shippedAt: _time(json['shipped_at']),
      deliveredAt: _time(json['delivered_at']),
      cancelledAt: _time(json['cancelled_at']),
      cancelReason: .fromApi(json['cancel_reason']),
      splitFrom: json['split_from'] as String? ?? '',
      refundedAt: _time(json['refunded_at']),
      refundedSatang: (json['refunded_satang'] as num?)?.toInt() ?? 0,
    );
  }

  double get totalBaht => totalSatang / 100;

  String get shortId => _short(id);

  /// [shortId] of the order these lines were split from.
  String get splitShortId => _short(splitFrom);

  static String _short(String id) => id.length <= 8 ? id : id.substring(id.length - 8);
}

DateTime? _time(Object? value) => value is String ? .tryParse(value) : null;
