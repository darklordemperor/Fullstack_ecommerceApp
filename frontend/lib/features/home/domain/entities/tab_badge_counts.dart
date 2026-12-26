/// The numbers on the Cart and Notifications tabs.
class TabBadgeCounts {
  const TabBadgeCounts({this.cartProducts = 0, this.unreadNotifications = 0});

  factory TabBadgeCounts.fromJson(Map<String, dynamic> json) => TabBadgeCounts(
    cartProducts: (json['cart_products'] as num? ?? 0).toInt(),
    unreadNotifications: (json['unread_notifications'] as num? ?? 0).toInt(),
  );

  /// Different products in the cart, whatever their variants and units.
  final int cartProducts;
  final int unreadNotifications;
}
