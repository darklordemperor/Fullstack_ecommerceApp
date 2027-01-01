import 'package:ecommerce_frontend/features/order/domain/entities/delivery_window.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

class SellerProfileModel {
  const SellerProfileModel({
    required this.id,
    required this.sellerId,
    required this.slug,
    required this.shopName,
    required this.status,
    required this.verified,
    required this.preferred,
    required this.followerCount,
    required this.productCount,
    required this.joinedAt,
    this.logoUrl,
    this.bannerUrl,
    this.description = '',
    this.location = '',
    this.shippingPolicy = '',
    this.returnPolicy = '',
    this.shippingFeeSatang = 0,
    this.freeShippingMinSatang = 0,
    this.deliveryTimes = const DeliveryTimesModel(),
    this.daysOff = const ShopDaysOffModel(),
    this.deliveryWindow,
    this.holidayUntil,
    this.holidayMessage = '',
    this.categories = const [],
    this.metrics = const SellerPublicMetricsModel(),
  });

  final String id;
  final String sellerId;
  final String slug;
  final String shopName;
  final String? logoUrl;
  final String? bannerUrl;
  final String description;
  final String location;
  final String shippingPolicy;
  final String returnPolicy;

  /// Charged once per order from this shop; 0 ships free.
  final int shippingFeeSatang;

  /// Orders reaching this merchandise subtotal ship free; 0 disables it.
  final int freeShippingMinSatang;
  final DeliveryTimesModel deliveryTimes;

  final ShopDaysOffModel daysOff;

  /// When an order placed today should arrive; null if the shop did not say.
  final DeliveryWindow? deliveryWindow;

  /// The day the shop takes orders again (`YYYY-MM-DD`); null while it is open.
  final String? holidayUntil;
  final String holidayMessage;
  final List<String> categories;
  final SellerPublicMetricsModel metrics;
  final String status;
  final bool verified;
  final bool preferred;
  final int followerCount;
  final int productCount;
  final DateTime? joinedAt;

  factory SellerProfileModel.fromJson(Map<String, dynamic> json) {
    return SellerProfileModel(
      id: json['id'] as String? ?? '',
      sellerId: json['seller_id'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      shopName: json['shop_name'] as String? ?? '',
      logoUrl: _optionalText(json['logo_url']),
      bannerUrl: _optionalText(json['banner_url']),
      description: json['description'] as String? ?? '',
      location: json['location'] as String? ?? '',
      shippingPolicy: json['shipping_policy'] as String? ?? '',
      returnPolicy: json['return_policy'] as String? ?? '',
      shippingFeeSatang: (json['shipping_fee_satang'] as num? ?? 0).toInt(),
      freeShippingMinSatang: (json['free_shipping_min_satang'] as num? ?? 0).toInt(),
      deliveryTimes: .fromJson(json),
      daysOff: .fromJson(json),
      deliveryWindow: .fromJson(json),
      holidayUntil: _optionalText(json['holiday_until']),
      holidayMessage: json['holiday_message'] as String? ?? '',
      categories: (json['categories'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .where((value) => value.isNotEmpty)
          .toList(growable: false),
      metrics: .fromJson(.from(json['metrics'] as Map? ?? const {})),
      status: json['status'] as String? ?? '',
      verified: json['verified'] as bool? ?? false,
      preferred: json['preferred'] as bool? ?? false,
      followerCount: (json['follower_count'] as num? ?? 0).toInt(),
      productCount: (json['product_count'] as num? ?? 0).toInt(),
      joinedAt: .tryParse(json['joined_at'] as String? ?? ''),
    );
  }

  SellerProfileModel withFollowers(int followerCount) {
    return SellerProfileModel(
      id: id,
      sellerId: sellerId,
      slug: slug,
      shopName: shopName,
      logoUrl: logoUrl,
      bannerUrl: bannerUrl,
      description: description,
      location: location,
      shippingPolicy: shippingPolicy,
      returnPolicy: returnPolicy,
      shippingFeeSatang: shippingFeeSatang,
      freeShippingMinSatang: freeShippingMinSatang,
      deliveryTimes: deliveryTimes,
      daysOff: daysOff,
      deliveryWindow: deliveryWindow,
      holidayUntil: holidayUntil,
      holidayMessage: holidayMessage,
      categories: categories,
      metrics: metrics,
      status: status,
      verified: verified,
      preferred: preferred,
      followerCount: followerCount,
      productCount: productCount,
      joinedAt: joinedAt,
    );
  }

  static String? _optionalText(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

/// How many working days a shop packs and calendar days its parcels travel; all
/// 0 while the shop did not say.
class DeliveryTimesModel {
  const DeliveryTimesModel({this.packingDays = 0, this.minDays = 0, this.maxDays = 0});

  factory DeliveryTimesModel.fromJson(Map<String, dynamic> json) => DeliveryTimesModel(
    packingDays: (json['packing_days'] as num? ?? 0).toInt(),
    minDays: (json['delivery_min_days'] as num? ?? 0).toInt(),
    maxDays: (json['delivery_max_days'] as num? ?? 0).toInt(),
  );

  static const maxPackingDays = 30;
  static const maxDeliveryDays = 60;

  final int packingDays;
  final int minDays;
  final int maxDays;

  bool get isSet => maxDays > 0;

  Map<String, dynamic> toJson() => {
    'packing_days': packingDays,
    'delivery_min_days': minDays,
    'delivery_max_days': maxDays,
  };
}

/// The days a shop packs nothing; it still takes orders then.
class ShopDaysOffModel {
  const ShopDaysOffModel({this.weekdays = const [], this.dates = const []});

  factory ShopDaysOffModel.fromJson(Map<String, dynamic> json) => ShopDaysOffModel(
    weekdays: [
      for (final day in json['closed_weekdays'] as List<dynamic>? ?? const []) (day as num).toInt(),
    ],
    dates: [for (final day in json['closed_dates'] as List<dynamic>? ?? const []) '$day'],
  );

  static const maxDates = 60;

  /// [DateTime.monday] to [DateTime.sunday].
  final List<int> weekdays;

  /// Single days on top of them, `YYYY-MM-DD`.
  final List<String> dates;

  bool get isEmpty => weekdays.isEmpty && dates.isEmpty;

  /// Switches a weekday, but never leaves the shop without a working day.
  ShopDaysOffModel toggled(int weekday) {
    final next = {...weekdays};
    if (!next.remove(weekday)) next.add(weekday);
    if (next.length == DateTime.daysPerWeek) return this;
    return ShopDaysOffModel(weekdays: next.toList()..sort(), dates: dates);
  }

  ShopDaysOffModel withDate(String day) =>
      ShopDaysOffModel(weekdays: weekdays, dates: {...dates, day}.toList()..sort());

  ShopDaysOffModel withoutDate(String day) => ShopDaysOffModel(
    weekdays: weekdays,
    dates: [
      for (final other in dates)
        if (other != day) other,
    ],
  );

  Map<String, dynamic> toJson() => {'closed_weekdays': weekdays, 'closed_dates': dates};
}

class SellerProfileDraft {
  const SellerProfileDraft({
    required this.description,
    required this.logoUrl,
    required this.bannerUrl,
    required this.location,
    required this.shippingPolicy,
    required this.returnPolicy,
    this.shippingFeeSatang = 0,
    this.freeShippingMinSatang = 0,
    this.deliveryTimes = const DeliveryTimesModel(),
    this.daysOff = const ShopDaysOffModel(),
  });

  final String description;
  final String logoUrl;
  final String bannerUrl;
  final String location;
  final String shippingPolicy;
  final String returnPolicy;
  final int shippingFeeSatang;
  final int freeShippingMinSatang;
  final DeliveryTimesModel deliveryTimes;
  final ShopDaysOffModel daysOff;

  Map<String, dynamic> toJson() => {
    'description': description.trim(),
    'logo_url': logoUrl.trim(),
    'banner_url': bannerUrl.trim(),
    'location': location.trim(),
    'shipping_policy': shippingPolicy.trim(),
    'return_policy': returnPolicy.trim(),
    'shipping_fee_satang': shippingFeeSatang,
    'free_shipping_min_satang': freeShippingMinSatang,
    ...deliveryTimes.toJson(),
    ...daysOff.toJson(),
  };
}

class SellerPublicMetricsModel {
  const SellerPublicMetricsModel({
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.unitsSold = 0,
    this.responseRate = 0,
    this.onTimeShippingRate = 0,
    this.averageShipHours = 0,
  });

  final double ratingAverage;
  final int ratingCount;
  final int unitsSold;
  final double responseRate;
  final double onTimeShippingRate;
  final double averageShipHours;

  factory SellerPublicMetricsModel.fromJson(Map<String, dynamic> json) {
    return SellerPublicMetricsModel(
      ratingAverage: (json['rating_average'] as num? ?? 0).toDouble(),
      ratingCount: (json['rating_count'] as num? ?? 0).toInt(),
      unitsSold: (json['units_sold'] as num? ?? 0).toInt(),
      responseRate: (json['response_rate'] as num? ?? 0).toDouble(),
      onTimeShippingRate: (json['on_time_shipping_rate'] as num? ?? 0).toDouble(),
      averageShipHours: (json['average_ship_hours'] as num? ?? 0).toDouble(),
    );
  }
}

class SellerFollowStatusModel {
  const SellerFollowStatusModel({
    required this.sellerId,
    required this.following,
    required this.notificationsEnabled,
    required this.followerCount,
    this.rewardCouponCode = '',
  });

  final String sellerId;
  final bool following;
  final bool notificationsEnabled;
  final int followerCount;
  final String rewardCouponCode;

  factory SellerFollowStatusModel.fromJson(Map<String, dynamic> json) {
    return SellerFollowStatusModel(
      sellerId: json['seller_id'] as String? ?? '',
      following: json['following'] as bool? ?? false,
      notificationsEnabled: json['notifications_enabled'] as bool? ?? false,
      followerCount: (json['follower_count'] as num? ?? 0).toInt(),
      rewardCouponCode: json['reward_coupon_code'] as String? ?? '',
    );
  }
}

class ShopVoucherModel {
  const ShopVoucherModel({
    required this.id,
    required this.code,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.minSpendSatang,
    required this.endsAt,
    this.maxDiscountSatang = 0,
  });

  final String id;
  final String code;
  final String description;
  final String discountType;
  final int discountValue;
  final int minSpendSatang;
  final int maxDiscountSatang;
  final DateTime? endsAt;

  factory ShopVoucherModel.fromJson(Map<String, dynamic> json) {
    return ShopVoucherModel(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      description: json['description'] as String? ?? '',
      discountType: json['discount_type'] as String? ?? '',
      discountValue: (json['discount_value'] as num? ?? 0).toInt(),
      minSpendSatang: (json['min_spend_satang'] as num? ?? 0).toInt(),
      maxDiscountSatang: (json['max_discount_satang'] as num? ?? 0).toInt(),
      endsAt: .tryParse(json['ends_at'] as String? ?? ''),
    );
  }
}

class FollowedSellerModel {
  const FollowedSellerModel({required this.profile, required this.notificationsEnabled});

  final SellerProfileModel profile;
  final bool notificationsEnabled;

  factory FollowedSellerModel.fromJson(Map<String, dynamic> json) {
    return FollowedSellerModel(
      profile: .fromJson(json),
      notificationsEnabled: json['notifications_enabled'] as bool? ?? false,
    );
  }
}

class FollowedSellerPageModel {
  const FollowedSellerPageModel({required this.items});

  final List<FollowedSellerModel> items;

  factory FollowedSellerPageModel.fromJson(Map<String, dynamic> json) {
    return FollowedSellerPageModel(
      items: (json['items'] as List<dynamic>? ?? const [])
          .map((item) => FollowedSellerModel.fromJson(.from(item as Map)))
          .toList(growable: false),
    );
  }
}

class SellerStorefrontData {
  const SellerStorefrontData({
    required this.profile,
    required this.products,
    this.bestsellers,
    this.newest,
    this.vouchers = const [],
    this.followStatus,
    this.followInProgress = false,
    this.notificationInProgress = false,
    this.productsLoading = false,
    this.searchQuery = '',
    this.category = '',
    this.sort = 'newest',
    this.minRating,
    this.actionError,
    this.actionErrorSerial = 0,
  });

  final SellerProfileModel profile;
  final ProductPageModel products;
  final ProductPageModel? bestsellers;
  final ProductPageModel? newest;
  final List<ShopVoucherModel> vouchers;
  final SellerFollowStatusModel? followStatus;
  final bool followInProgress;
  final bool notificationInProgress;
  final bool productsLoading;
  final String searchQuery;
  final String category;
  final String sort;

  /// Lowest average rating listed; null lists every product.
  final int? minRating;
  final Object? actionError;
  final int actionErrorSerial;

  SellerStorefrontData copyWith({
    SellerProfileModel? profile,
    SellerFollowStatusModel? followStatus,
    bool? followInProgress,
    bool? notificationInProgress,
    bool? productsLoading,
    ProductPageModel? products,
    ProductPageModel? bestsellers,
    ProductPageModel? newest,
    List<ShopVoucherModel>? vouchers,
    String? searchQuery,
    String? category,
    String? sort,
    int? Function()? minRating,
    Object? actionError,
    bool clearActionError = false,
    int? actionErrorSerial,
  }) {
    return SellerStorefrontData(
      profile: profile ?? this.profile,
      products: products ?? this.products,
      bestsellers: bestsellers ?? this.bestsellers,
      newest: newest ?? this.newest,
      vouchers: vouchers ?? this.vouchers,
      followStatus: followStatus ?? this.followStatus,
      followInProgress: followInProgress ?? this.followInProgress,
      notificationInProgress: notificationInProgress ?? this.notificationInProgress,
      productsLoading: productsLoading ?? this.productsLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      category: category ?? this.category,
      sort: sort ?? this.sort,
      minRating: minRating == null ? this.minRating : minRating(),
      actionError: clearActionError ? null : actionError ?? this.actionError,
      actionErrorSerial: actionErrorSerial ?? this.actionErrorSerial,
    );
  }
}
