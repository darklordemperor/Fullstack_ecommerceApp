import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/shop_staff_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_staff_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'shop_staff_provider.g.dart';

@riverpod
ShopStaffRepository shopStaffRepository(Ref ref) => ShopStaffRepositoryImpl(ref.watch(dioProvider));

bool _mayBeStaff(UserModel? user) => user != null && !user.isAdmin && !user.role.contains('seller');

Duration? _noRetry(int count, Object error) => null;

/// The shop the signed-in user works for. Sellers and admins cannot be staff,
/// so nothing is asked for them.
@Riverpod(retry: _noRetry)
class MyShopWork extends _$MyShopWork {
  @override
  Future<ShopWork> build() async {
    ref.watch(sessionEpochProvider);
    final customer = ref.watch(authProvider.select((auth) => _mayBeStaff(auth.user)));
    // An invitation shows once the address is confirmed.
    ref.watch(authProvider.select((auth) => auth.user?.emailVerified));
    if (!customer) return const ShopWork();
    return ref.read(shopStaffRepositoryProvider).myWork();
  }

  /// Returns why it failed; null when the user now works for the shop.
  Future<Object?> accept(String id) => _change((staff) => staff.accept(id));

  Future<Object?> leave(String id) => _change((staff) => staff.leave(id));

  Future<Object?> _change(Future<void> Function(ShopStaffRepository) change) async {
    try {
      await change(ref.read(shopStaffRepositoryProvider));
      return null;
    } catch (error) {
      return error;
    } finally {
      if (ref.mounted) ref.invalidateSelf();
    }
  }
}

/// The people who work for the signed-in seller's shop.
@riverpod
class ShopStaffList extends _$ShopStaffList {
  @override
  Future<List<ShopStaffMember>> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(shopStaffRepositoryProvider).staff();
  }

  /// Returns why it failed; null when the person was invited.
  Future<Object?> invite(String email, Set<StaffPermission> permissions) =>
      _change((staff) => staff.invite(email, permissions));

  Future<Object?> setPermissions(String id, Set<StaffPermission> permissions) =>
      _change((staff) => staff.setPermissions(id, permissions));

  Future<Object?> remove(String id) => _change((staff) => staff.remove(id));

  Future<Object?> _change(Future<void> Function(ShopStaffRepository) change) async {
    try {
      await change(ref.read(shopStaffRepositoryProvider));
      if (ref.mounted) ref.invalidateSelf();
      return null;
    } catch (error) {
      return error;
    }
  }
}

/// What staff did for the shop, a page at a time.
@riverpod
class StaffActivityLog extends _$StaffActivityLog with PagedListNotifierMixin<StaffActivity> {
  @override
  Future<PagedList<StaffActivity>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(shopStaffRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<StaffActivity>> fetchPage(int page) =>
      ref.read(shopStaffRepositoryProvider).activity(page: page);

  @override
  Object keyOf(StaffActivity item) => item.id;
}
