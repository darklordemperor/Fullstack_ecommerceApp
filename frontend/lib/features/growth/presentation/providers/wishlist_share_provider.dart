import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/growth/data/repositories/wishlist_share_repository_impl.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/wishlist_share_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'wishlist_share_provider.g.dart';

@Riverpod(keepAlive: true)
WishlistShareRepository wishlistShareRepository(Ref ref) =>
    WishlistShareRepositoryImpl(ref.watch(dioProvider));

/// The code of the customer's own link, null while the wishlist is private.
@riverpod
class WishlistShare extends _$WishlistShare {
  @override
  Future<String?> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(wishlistShareRepositoryProvider).code();
  }

  Future<void> start() => _change((shares) => shares.start());

  Future<void> stop() => _change((shares) async {
    await shares.stop();
    return null;
  });

  /// Loading and a failure keep what was known, so the sheet still shows
  /// whether the wishlist is shared.
  Future<void> _change(Future<String?> Function(WishlistShareRepository shares) change) async {
    final shares = ref.read(wishlistShareRepositoryProvider);
    state = const AsyncLoading();
    try {
      final code = await change(shares);
      if (!ref.mounted) return;
      state = AsyncData(code);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

/// The products behind somebody's link.
@riverpod
Future<List<ProductModel>> sharedWishlist(Ref ref, String code) =>
    ref.watch(wishlistShareRepositoryProvider).products(code);
