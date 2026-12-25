import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';

/// Domain contract for a shop's staff: the owner's list, and the user's own
/// work for a shop.
abstract interface class ShopStaffRepository {
  Future<List<ShopStaffMember>> staff();

  Future<void> invite(String email, Set<StaffPermission> permissions);

  Future<void> setPermissions(String id, Set<StaffPermission> permissions);

  Future<void> remove(String id);

  /// What staff did in the last 90 days, newest first.
  Future<PagedList<StaffActivity>> activity({int page = 1});

  Future<ShopWork> myWork();

  Future<void> accept(String id);

  /// Stops working for the shop, or declines an invitation.
  Future<void> leave(String id);
}
