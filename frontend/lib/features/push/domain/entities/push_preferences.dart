import 'package:meta/meta.dart';

/// The kinds of notification a customer can stop receiving as pushes. The
/// in-app inbox always receives every notification.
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
  wishlistDeals('wishlist_deals');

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
  });

  factory PushPreferences.fromJson(Map<String, dynamic> json) => PushPreferences(
        orders: json[PushCategory.orders.wireName] as bool? ?? true,
        stockAlerts: json[PushCategory.stockAlerts.wireName] as bool? ?? true,
        questions: json[PushCategory.questions.wireName] as bool? ?? true,
        shops: json[PushCategory.shops.wireName] as bool? ?? true,
        wishlistDeals: json[PushCategory.wishlistDeals.wireName] as bool? ?? true,
      );

  final bool orders;
  final bool stockAlerts;
  final bool questions;
  final bool shops;
  final bool wishlistDeals;

  bool allows(PushCategory category) => switch (category) {
        PushCategory.orders => orders,
        PushCategory.stockAlerts => stockAlerts,
        PushCategory.questions => questions,
        PushCategory.shops => shops,
        PushCategory.wishlistDeals => wishlistDeals,
      };

  /// These preferences with [category] turned on or off.
  PushPreferences withCategory(PushCategory category, {required bool enabled}) => PushPreferences(
        orders: category == PushCategory.orders ? enabled : orders,
        stockAlerts: category == PushCategory.stockAlerts ? enabled : stockAlerts,
        questions: category == PushCategory.questions ? enabled : questions,
        shops: category == PushCategory.shops ? enabled : shops,
        wishlistDeals: category == PushCategory.wishlistDeals ? enabled : wishlistDeals,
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
      other.wishlistDeals == wishlistDeals;

  @override
  int get hashCode => Object.hash(orders, stockAlerts, questions, shops, wishlistDeals);
}
