import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/shop_sections_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_sections_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_sections_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'shop_sections_provider.g.dart';

@riverpod
ShopSectionsRepository shopSectionsRepository(Ref ref) =>
    ShopSectionsRepositoryImpl(ref.watch(dioProvider));

/// What a shop features on its page and its own sections.
@riverpod
Future<ShopSectionsView> shopSections(Ref ref, String sellerKey) =>
    ref.watch(shopSectionsRepositoryProvider).ofShop(sellerKey);

/// How the signed-in seller arranges the shop's page.
@riverpod
class MyShopSections extends _$MyShopSections {
  @override
  Future<ShopSectionsModel> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(shopSectionsRepositoryProvider).mine();
  }

  /// Returns why it failed; null when it was saved.
  Future<Object?> save(ShopSectionsModel sections) async {
    try {
      final saved = await ref.read(shopSectionsRepositoryProvider).save(sections);
      if (!ref.mounted) return null;
      state = AsyncData(saved);
      ref.invalidate(shopSectionsProvider);
      return null;
    } catch (error) {
      return error;
    }
  }
}
