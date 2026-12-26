/// A short message a shop sent to its followers.
class ShopNews {
  const ShopNews({
    required this.id,
    required this.sellerId,
    required this.text,
    required this.createdAt,
    this.productId,
  });

  factory ShopNews.fromJson(Map<String, dynamic> json) => ShopNews(
    id: json['id'] as String,
    sellerId: json['seller_id'] as String? ?? '',
    text: json['text'] as String? ?? '',
    createdAt: .parse(json['created_at'] as String),
    productId: json['product_id'] as String?,
  );

  final String id;
  final String sellerId;
  final String text;
  final DateTime createdAt;

  /// The product the message is about, if any.
  final String? productId;

  /// How long a message can be, as on the server.
  static const minLength = 5;
  static const maxLength = 300;
}

/// The shop's own messages and how many more it can send now.
class ShopNewsOverview {
  const ShopNewsOverview({required this.items, required this.leftThisWeek});

  factory ShopNewsOverview.fromJson(Map<String, dynamic> json) => ShopNewsOverview(
    items: [
      for (final item in (json['items'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>())
        .fromJson(item),
    ],
    leftThisWeek: (json['left_this_week'] as num? ?? 0).toInt(),
  );

  final List<ShopNews> items;
  final int leftThisWeek;
}
