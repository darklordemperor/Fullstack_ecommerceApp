import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// A photo a customer attached to a review, with its list-size thumbnail.
class ReviewPhotoModel {
  const ReviewPhotoModel({required this.url, required this.thumbnailUrl});

  factory ReviewPhotoModel.fromJson(Map<String, dynamic> json) => ReviewPhotoModel(
    url: json['url'] as String? ?? '',
    thumbnailUrl: json['thumbnail_url'] as String? ?? '',
  );

  final String url;
  final String thumbnailUrl;
}

class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.customerName,
    required this.rating,
    required this.title,
    required this.body,
    required this.verifiedPurchase,
    required this.createdAt,
    this.photos = const [],
    this.productId = '',
    this.productName,
    this.sellerReply,
    this.helpfulCount = 0,
  });

  final String id;
  final String customerName;
  final int rating;
  final String title;
  final String body;
  final bool verifiedPurchase;
  final DateTime? createdAt;

  /// Empty for reviews without photos and after the author's account erasure.
  final List<ReviewPhotoModel> photos;
  final String productId;

  /// Set in the seller's own list of reviews.
  final String? productName;

  /// The shop's one public reply; null without one.
  final String? sellerReply;

  /// How many customers marked the review as helpful.
  final int helpfulCount;

  factory ReviewModel.fromJson(Map<String, dynamic> json) => ReviewModel(
    id: json['id'] as String? ?? '',
    customerName: json['customer_name'] as String? ?? '',
    rating: (json['rating'] as num? ?? 0).toInt(),
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    verifiedPurchase: json['verified_purchase'] as bool? ?? false,
    createdAt: .tryParse(json['created_at'] as String? ?? ''),
    photos: (json['photos'] as List<dynamic>? ?? const <dynamic>[])
        .map((photo) => ReviewPhotoModel.fromJson(.from(photo as Map)))
        .where((photo) => photo.url.isNotEmpty)
        .toList(growable: false),
    productId: json['product_id'] as String? ?? '',
    productName: json['product_name'] as String?,
    sellerReply: json['seller_reply'] as String?,
    helpfulCount: (json['helpful_count'] as num? ?? 0).toInt(),
  );
}

/// Which reviews of a product come first; the names are the API's.
enum ReviewOrder { newest, helpful }

/// Which reviews of a product to show; empty shows all.
class ReviewFilter {
  const ReviewFilter({this.stars, this.photosOnly = false});

  /// Only reviews with exactly this many stars.
  final int? stars;
  final bool photosOnly;

  bool get isEmpty => stars == null && !photosOnly;
}

class ReviewPageModel {
  const ReviewPageModel({
    required this.items,
    required this.meta,
    required this.average,
    required this.count,
    this.stars = const {},
    this.withPhotos = 0,
  });

  final List<ReviewModel> items;
  final PageMetaModel meta;
  final double average;

  /// All reviews of the product, whatever the filter; so are the two below.
  final int count;

  /// How many reviews gave each number of stars.
  final Map<int, int> stars;
  final int withPhotos;

  factory ReviewPageModel.fromJson(Map<String, dynamic> json) {
    final summary = Map<String, dynamic>.from(json['summary'] as Map? ?? const <String, Object?>{});
    return ReviewPageModel(
      items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
          .map((item) => ReviewModel.fromJson(.from(item as Map)))
          .toList(growable: false),
      meta: .fromJson(.from(json['meta'] as Map? ?? const <String, Object?>{})),
      average: (summary['average'] as num? ?? 0).toDouble(),
      count: (summary['count'] as num? ?? 0).toInt(),
      stars: {
        for (final MapEntry(:key, :value)
            in (summary['stars'] as Map? ?? const <String, Object?>{}).entries)
          int.parse('$key'): (value as num).toInt(),
      },
      withPhotos: (summary['with_photos'] as num? ?? 0).toInt(),
    );
  }
}

class ReviewEligibilityModel {
  const ReviewEligibilityModel({required this.eligible, required this.reason});

  final bool eligible;
  final String reason;

  factory ReviewEligibilityModel.fromJson(Map<String, dynamic> json) {
    return ReviewEligibilityModel(
      eligible: json['eligible'] as bool? ?? false,
      reason: json['reason'] as String? ?? 'delivered_purchase_required',
    );
  }
}

class CouponQuoteModel {
  const CouponQuoteModel({
    required this.code,
    required this.subtotalSatang,
    required this.discountSatang,
    required this.totalSatang,
    this.ownerType = '',
    this.fundedBy = '',
    this.stackingGroup = '',
    this.eligibleSubtotalSatang = 0,
  });

  final String code;
  final String ownerType;
  final String fundedBy;
  final String stackingGroup;
  final int subtotalSatang;
  final int eligibleSubtotalSatang;
  final int discountSatang;
  final int totalSatang;

  double get discountBaht => discountSatang / 100;
  double get totalBaht => totalSatang / 100;

  factory CouponQuoteModel.fromJson(Map<String, dynamic> json) => CouponQuoteModel(
    code: json['code'] as String? ?? '',
    ownerType: json['owner_type'] as String? ?? '',
    fundedBy: json['funded_by'] as String? ?? '',
    stackingGroup: json['stacking_group'] as String? ?? '',
    subtotalSatang: (json['subtotal_satang'] as num? ?? 0).toInt(),
    eligibleSubtotalSatang: (json['eligible_subtotal_satang'] as num? ?? 0).toInt(),
    discountSatang: (json['discount_satang'] as num? ?? 0).toInt(),
    totalSatang: (json['total_satang'] as num? ?? 0).toInt(),
  );
}

class CouponSelectionModel {
  const CouponSelectionModel({this.sellerCode, this.platformCode});

  final String? sellerCode;
  final String? platformCode;

  bool get hasCoupons => sellerCode != null || platformCode != null;

  Map<String, dynamic> toJson() => {
    'seller_coupon_code': ?sellerCode,
    'platform_coupon_code': ?platformCode,
  };

  factory CouponSelectionModel.fromInputs({
    required String sellerCode,
    required String platformCode,
  }) {
    final normalizedSeller = sellerCode.trim().toUpperCase();
    final normalizedPlatform = platformCode.trim().toUpperCase();
    return CouponSelectionModel(
      sellerCode: normalizedSeller.isEmpty ? null : normalizedSeller,
      platformCode: normalizedPlatform.isEmpty ? null : normalizedPlatform,
    );
  }
}

class CouponStackQuoteModel {
  const CouponStackQuoteModel({
    required this.applications,
    required this.subtotalSatang,
    required this.sellerDiscountSatang,
    required this.platformDiscountSatang,
    required this.totalDiscountSatang,
    required this.totalSatang,
  });

  final List<CouponQuoteModel> applications;
  final int subtotalSatang;
  final int sellerDiscountSatang;
  final int platformDiscountSatang;
  final int totalDiscountSatang;
  final int totalSatang;

  double get totalBaht => totalSatang / 100;

  CouponSelectionModel get selection {
    String? sellerCode;
    String? platformCode;
    for (final application in applications) {
      if (application.ownerType == 'seller') {
        sellerCode = application.code;
      } else if (application.ownerType == 'platform') {
        platformCode = application.code;
      }
    }
    return CouponSelectionModel(sellerCode: sellerCode, platformCode: platformCode);
  }

  factory CouponStackQuoteModel.fromJson(Map<String, dynamic> json) {
    final rawApplications = json['applications'] as List<dynamic>? ?? const <dynamic>[];
    return CouponStackQuoteModel(
      applications: rawApplications
          .map((item) => CouponQuoteModel.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      subtotalSatang: (json['subtotal_satang'] as num? ?? 0).toInt(),
      sellerDiscountSatang: (json['seller_discount_satang'] as num? ?? 0).toInt(),
      platformDiscountSatang: (json['platform_discount_satang'] as num? ?? 0).toInt(),
      totalDiscountSatang: (json['total_discount_satang'] as num? ?? 0).toInt(),
      totalSatang: (json['total_satang'] as num? ?? 0).toInt(),
    );
  }
}

class CouponQuoteLineModel {
  const CouponQuoteLineModel({
    required this.productId,
    required this.quantity,
    this.variantId = '',
  });

  final String productId;
  final String variantId;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    if (variantId.isNotEmpty) 'variant_id': variantId,
    'quantity': quantity,
  };
}

class AppNotificationModel {
  const AppNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.data,
    required this.readAt,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final Map<String, String> data;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool get isUnread => readAt == null;

  /// The product to open when the notification is tapped: back in stock, a
  /// wishlist price drop or flash sale, a question or review answered, a
  /// purchase to review, removed content, or (for sellers) a new question. Null otherwise.
  String? get productIdToOpen => switch ((type, data['product_id'])) {
    (
      'back_in_stock' ||
          'price_drop' ||
          'wishlist_flash_sale' ||
          'question_answered' ||
          'review_reply' ||
          'review_reminder' ||
          'shop_news' ||
          'product_question' ||
          'content_removed',
      final String id,
    )
        when id.isNotEmpty =>
      id,
    _ => null,
  };

  /// The seller's own product that runs low, to open its stock for editing.
  String? get lowStockProductId => switch ((type, data['product_id'])) {
    ('low_stock', final String id) when id.isNotEmpty => id,
    _ => null,
  };

  /// The conversation a new chat message, or the removal of one of the
  /// user's chat messages, opens; `side` in [data] says whether it is the
  /// user's own chat or their shop's.
  String? get conversationIdToOpen => switch ((type, data['conversation_id'])) {
    ('chat_message' || 'content_removed', final String id) when id.isNotEmpty => id,
    _ => null,
  };

  /// Whether a return notice opens the user's returns (false), their shop's
  /// returns (true), or is not a return notice (null). The shop hears of new
  /// requests and parcels on their way back; the customer of the rest.
  bool? get opensShopReturns => switch ((type, data['event'])) {
    ('return_update', 'requested' || 'shipped_back') => true,
    ('return_update', _) => false,
    _ => null,
  };

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) => AppNotificationModel(
    id: json['id'] as String? ?? '',
    type: json['type'] as String? ?? '',
    title: json['title'] as String? ?? '',
    body: json['body'] as String? ?? '',
    data: (json['data'] as Map<String, dynamic>? ?? const <String, Object?>{}).map(
      (key, value) => MapEntry(key, switch (value) {
        final Object v => v.toString(),
        null => '',
      }),
    ),
    readAt: .tryParse(json['read_at'] as String? ?? ''),
    createdAt: .tryParse(json['created_at'] as String? ?? ''),
  );
}

class NotificationPageModel {
  const NotificationPageModel({required this.items, required this.meta, required this.unreadCount});

  final List<AppNotificationModel> items;
  final PageMetaModel meta;
  final int unreadCount;

  factory NotificationPageModel.fromJson(Map<String, dynamic> json) => NotificationPageModel(
    items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => AppNotificationModel.fromJson(.from(item as Map)))
        .toList(growable: false),
    meta: .fromJson(.from(json['meta'] as Map? ?? const <String, Object?>{})),
    unreadCount: (json['unread_count'] as num? ?? 0).toInt(),
  );
}

class SupportMessageModel {
  const SupportMessageModel({
    required this.id,
    required this.authorRole,
    required this.body,
    required this.createdAt,
    this.photo,
  });

  final String id;
  final String authorRole;

  /// Empty when the message is only a [photo].
  final String body;
  final ReviewPhotoModel? photo;
  final DateTime? createdAt;

  factory SupportMessageModel.fromJson(Map<String, dynamic> json) => SupportMessageModel(
    id: json['id'] as String? ?? '',
    authorRole: json['author_role'] as String? ?? '',
    body: json['body'] as String? ?? '',
    createdAt: .tryParse(json['created_at'] as String? ?? ''),
    photo: switch (json['photo']) {
      final Map<String, dynamic> photo => .fromJson(photo),
      _ => null,
    },
  );
}

class SupportTicketModel {
  const SupportTicketModel({
    required this.id,
    required this.subject,
    required this.category,
    required this.status,
    required this.priority,
    required this.messages,
    required this.updatedAt,
  });

  final String id;
  final String subject;
  final String category;
  final String status;
  final String priority;
  final List<SupportMessageModel> messages;
  final DateTime? updatedAt;

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) => SupportTicketModel(
    id: json['id'] as String? ?? '',
    subject: json['subject'] as String? ?? '',
    category: json['category'] as String? ?? '',
    status: json['status'] as String? ?? '',
    priority: json['priority'] as String? ?? '',
    messages: (json['messages'] as List<dynamic>? ?? const <dynamic>[])
        .map((message) => SupportMessageModel.fromJson(.from(message as Map)))
        .toList(growable: false),
    updatedAt: .tryParse(json['updated_at'] as String? ?? ''),
  );
}

class RefundRequestModel {
  const RefundRequestModel({
    required this.id,
    required this.orderId,
    required this.reason,
    required this.status,
    required this.riskScore,
    required this.riskSignals,
    required this.resolution,
    required this.amountSatang,
    required this.currency,
    required this.paymentProvider,
    required this.paymentReference,
    required this.providerRefundId,
    required this.providerStatus,
    required this.providerFailureReason,
    required this.providerRequestedAt,
    required this.nextReconcileAt,
    required this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String orderId;
  final String reason;
  final String status;
  final int riskScore;
  final List<String> riskSignals;
  final String resolution;
  final int amountSatang;
  final String currency;
  final String paymentProvider;
  final String paymentReference;
  final String? providerRefundId;
  final String? providerStatus;
  final String? providerFailureReason;
  final DateTime? providerRequestedAt;
  final DateTime? nextReconcileAt;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isProcessing => status == 'approved_pending_provider';

  factory RefundRequestModel.fromJson(Map<String, dynamic> json) => RefundRequestModel(
    id: json['id'] as String? ?? '',
    orderId: json['order_id'] as String? ?? '',
    reason: json['reason'] as String? ?? '',
    status: json['status'] as String? ?? '',
    riskScore: (json['risk_score'] as num? ?? 0).toInt(),
    riskSignals: (json['risk_signals'] as List<dynamic>? ?? const <dynamic>[])
        .map((signal) => signal.toString())
        .toList(growable: false),
    resolution: json['resolution'] as String? ?? '',
    amountSatang: (json['amount_satang'] as num? ?? 0).toInt(),
    currency: json['currency'] as String? ?? 'thb',
    paymentProvider: json['payment_provider'] as String? ?? '',
    paymentReference: json['payment_reference'] as String? ?? '',
    providerRefundId: json['provider_refund_id'] as String?,
    providerStatus: json['provider_status'] as String?,
    providerFailureReason: json['provider_failure_reason'] as String?,
    providerRequestedAt: .tryParse(json['provider_requested_at'] as String? ?? ''),
    nextReconcileAt: .tryParse(json['next_reconcile_at'] as String? ?? ''),
    completedAt: .tryParse(json['completed_at'] as String? ?? ''),
    createdAt: .tryParse(json['created_at'] as String? ?? ''),
    updatedAt: .tryParse(json['updated_at'] as String? ?? ''),
  );
}
