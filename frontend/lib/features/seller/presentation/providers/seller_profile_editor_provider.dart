import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'seller_profile_editor_provider.g.dart';

@riverpod
class SellerProfileEditor extends _$SellerProfileEditor {
  @override
  Future<SellerProfileModel> build() {
    return ref.read(sellerRepositoryProvider).profile();
  }

  Future<bool> save(SellerProfileDraft draft) async {
    state = const AsyncLoading<SellerProfileModel>();
    try {
      final profile = await ref.read(sellerRepositoryProvider).updateProfile(draft);
      state = AsyncData(profile);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}
