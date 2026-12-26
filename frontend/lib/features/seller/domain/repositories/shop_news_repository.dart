import 'package:ecommerce_frontend/features/seller/domain/entities/shop_news.dart';

/// Messages shops send to their followers.
abstract interface class ShopNewsRepository {
  /// The latest messages of the shop [sellerKey], newest first.
  Future<List<ShopNews>> ofShop(String sellerKey);

  /// The signed-in seller's own messages.
  Future<ShopNewsOverview> mine();

  Future<void> send(String text, {String? productId});

  /// Takes a message back, out of the followers' notifications too.
  Future<void> remove(String id);
}
