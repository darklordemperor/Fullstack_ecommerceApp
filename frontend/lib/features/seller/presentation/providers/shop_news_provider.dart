import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/shop_news_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_news.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_news_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'shop_news_provider.g.dart';

@riverpod
ShopNewsRepository shopNewsRepository(Ref ref) => ShopNewsRepositoryImpl(ref.watch(dioProvider));

/// The latest messages on a shop's page.
@riverpod
Future<List<ShopNews>> shopNews(Ref ref, String sellerKey) =>
    ref.watch(shopNewsRepositoryProvider).ofShop(sellerKey);

/// The signed-in seller's own messages.
@riverpod
class MyShopNews extends _$MyShopNews {
  @override
  Future<ShopNewsOverview> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(shopNewsRepositoryProvider).mine();
  }

  /// Sends a message. Returns why it failed; null when it was sent.
  Future<Object?> send(String text, {String? productId}) =>
      _change((repository) => repository.send(text, productId: productId));

  /// Takes a message back. Returns why it failed; null when it is gone.
  Future<Object?> remove(String id) => _change((repository) => repository.remove(id));

  Future<Object?> _change(Future<void> Function(ShopNewsRepository) change) async {
    try {
      await change(ref.read(shopNewsRepositoryProvider));
    } catch (error) {
      return error;
    }
    if (ref.mounted) ref.invalidateSelf();
    return null;
  }
}
