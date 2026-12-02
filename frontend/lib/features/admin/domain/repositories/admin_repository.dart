import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// Domain contract for platform administration reads and moderation actions.
abstract interface class AdminRepository {
  Future<Map<String, dynamic>> stats();

  /// One page (1-based) of each list, newest first. The server applies
  /// [search] to every record, so later pages hold the remaining matches.
  Future<PagedList<UserModel>> users({
    int page = 1,
    String search = '',
    AdminUserStatus status = AdminUserStatus.all,
  });
  Future<PagedList<ProductModel>> products({int page = 1, String search = ''});
  Future<PagedList<OrderModel>> orders({int page = 1, String search = ''});
  Future<void> setBanned(String userId, {required bool banned});
  Future<void> approveSeller(String userId);
  Future<void> deleteProduct(String productId);
}
