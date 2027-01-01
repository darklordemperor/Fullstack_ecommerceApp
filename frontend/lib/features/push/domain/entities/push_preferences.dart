import 'package:meta/meta.dart';

/// What a customer can stop receiving: kinds of push notification, and the
/// order emails. The in-app inbox receives every notification but review
/// reminders that are off.
enum PushCategory {
  /// Payments, shipping, refunds and support replies.
  orders('orders'),

  /// Back-in-stock alerts.
  stockAlerts('stock_alerts'),

  /// Answers to the customer's questions, and new questions for a seller.
  questions('questions'),

  /// New products, vouchers and rewards from followed shops.
  shops('shops'),

  /// Price cuts and flash sales on wishlisted products.
  wishlistDeals('wishlist_deals'),

  /// Emails, not pushes, when an order is paid, shipped, delivered or
  /// refunded.
  orderEmails('order_emails'),

  /// One reminder per order to review it, some days after delivery. Off, not
  /// even the inbox gets it.
  reviewReminders('review_reminders'),

  /// News from followed shops. Off, not even the inbox gets it.
  shopNews('shop_news'),

  /// One reminder of a cart left alone for some days. Off, not even the inbox
  /// gets it.
  cartReminders('cart_reminders'),

  /// Points and saved vouchers about to expire, each once. Off, not even the
  /// inbox gets it.
  expiryReminders('expiry_reminders');

  const PushCategory(this.wireName);

  /// The field name the API uses.
  final String wireName;
}

/// Which categories the signed-in user wants pushed to their devices
/// (GET/PUT /users/me/notification-preferences). Every category is on until
/// the user turns it off.
@immutable
class PushPreferences {
  const PushPreferences({
    this.orders = true,
    this.stockAlerts = true,
    this.questions = true,
    this.shops = true,
    this.wishlistDeals = true,
    this.orderEmails = true,
    this.reviewReminders = true,
    this.shopNews = true,
    this.cartReminders = true,
    this.expiryReminders = true,
  });

  factory PushPreferences.fromJson(Map<String, dynamic> json) => PushPreferences(
    orders: json[PushCategory.orders.wireName] as bool? ?? true,
    stockAlerts: json[PushCategory.stockAlerts.wireName] as bool? ?? true,
    questions: json[PushCategory.questions.wireName] as bool? ?? true,
    shops: json[PushCategory.shops.wireName] as bool? ?? true,
    wishlistDeals: json[PushCategory.wishlistDeals.wireName] as bool? ?? true,
    orderEmails: json[PushCategory.orderEmails.wireName] as bool? ?? true,
    reviewReminders: json[PushCategory.reviewReminders.wireName] as bool? ?? true,
    shopNews: json[PushCategory.shopNews.wireName] as bool? ?? true,
    cartReminders: json[PushCategory.cartReminders.wireName] as bool? ?? true,
    expiryReminders: json[PushCategory.expiryReminders.wireName] as bool? ?? true,
  );

  final bool orders;
  final bool stockAlerts;
  final bool questions;
  final bool shops;
  final bool wishlistDeals;
  final bool orderEmails;
  final bool reviewReminders;
  final bool shopNews;
  final bool cartReminders;
  final bool expiryReminders;

  bool allows(PushCategory category) => switch (category) {
    .orders => orders,
    .stockAlerts => stockAlerts,
    .questions => questions,
    .shops => shops,
    .wishlistDeals => wishlistDeals,
    .orderEmails => orderEmails,
    .reviewReminders => reviewReminders,
    .shopNews => shopNews,
    .cartReminders => cartReminders,
    .expiryReminders => expiryReminders,
  };

  /// These preferences with [category] turned on or off.
  PushPreferences withCategory(PushCategory category, {required bool enabled}) => PushPreferences(
    orders: category == .orders ? enabled : orders,
    stockAlerts: category == .stockAlerts ? enabled : stockAlerts,
    questions: category == .questions ? enabled : questions,
    shops: category == .shops ? enabled : shops,
    wishlistDeals: category == .wishlistDeals ? enabled : wishlistDeals,
    orderEmails: category == .orderEmails ? enabled : orderEmails,
    reviewReminders: category == .reviewReminders ? enabled : reviewReminders,
    shopNews: category == .shopNews ? enabled : shopNews,
    cartReminders: category == .cartReminders ? enabled : cartReminders,
    expiryReminders: category == .expiryReminders ? enabled : expiryReminders,
  );

  Map<String, Object> toJson() => {
    for (final category in PushCategory.values) category.wireName: allows(category),
  };

  @override
  bool operator ==(Object other) =>
      other is PushPreferences &&
      other.orders == orders &&
      other.stockAlerts == stockAlerts &&
      other.questions == questions &&
      other.shops == shops &&
      other.wishlistDeals == wishlistDeals &&
      other.orderEmails == orderEmails &&
      other.reviewReminders == reviewReminders &&
      other.shopNews == shopNews &&
      other.cartReminders == cartReminders &&
      other.expiryReminders == expiryReminders;

  @override
  int get hashCode => Object.hash(
    orders,
    stockAlerts,
    questions,
    shops,
    wishlistDeals,
    orderEmails,
    reviewReminders,
    shopNews,
    cartReminders,
    expiryReminders,
  );
}
