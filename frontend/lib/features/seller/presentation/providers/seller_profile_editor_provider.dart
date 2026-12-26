import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_repository.dart';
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
      if (!ref.mounted) return true;
      state = AsyncData(profile);
      return true;
    } catch (error, stackTrace) {
      if (!ref.mounted) return false;
      state = AsyncError(error, stackTrace);
      return false;
    }
  }

  /// Closes the shop until [until]. Returns why it failed; null when it did
  /// not. The form keeps what was typed in it.
  Future<Object?> startHoliday(DateTime until, String message) =>
      _holiday((seller) => seller.startHoliday(until, message));

  Future<Object?> endHoliday() => _holiday((seller) => seller.endHoliday());

  Future<Object?> _holiday(
    Future<SellerProfileModel> Function(SellerRepository seller) change,
  ) async {
    try {
      final profile = await change(ref.read(sellerRepositoryProvider));
      if (ref.mounted) state = AsyncData(profile);
      return null;
    } catch (error) {
      return error;
    }
  }
}
