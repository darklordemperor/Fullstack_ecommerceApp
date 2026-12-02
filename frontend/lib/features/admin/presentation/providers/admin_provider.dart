import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'admin_provider.g.dart';

@Riverpod(keepAlive: true)
AdminRepository adminRepository(Ref ref) => AdminRepositoryImpl(ref.watch(dioProvider));

@Riverpod(keepAlive: true)
Future<Map<String, dynamic>> adminStats(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(adminRepositoryProvider).stats();
}

/// Maximum admin search length; the API rejects longer searches.
const adminSearchMaxLength = 100;

/// The search applied on the server to every admin list; blank lists all.
@Riverpod(keepAlive: true)
class AdminSearch extends _$AdminSearch {
  @override
  String build() {
    ref.watch(sessionEpochProvider);
    return '';
  }

  /// Applies [value]; the lists reload from their first page when it changes.
  void apply(String value) {
    final next = value.trim();
    if (next != state) state = next;
  }
}

/// The account status the admin user list is narrowed to on the server.
@Riverpod(keepAlive: true)
class AdminUserStatusFilter extends _$AdminUserStatusFilter {
  @override
  AdminUserStatus build() {
    ref.watch(sessionEpochProvider);
    return AdminUserStatus.all;
  }

  /// Narrows the list; it reloads from its first page when this changes.
  void select(AdminUserStatus status) {
    if (status != state) state = status;
  }
}

/// Every account matching the admin search and status, a page at a time.
@Riverpod(keepAlive: true)
class AdminUsers extends _$AdminUsers with PagedListNotifier<UserModel> {
  @override
  Future<PagedList<UserModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminSearchProvider)
      ..watch(adminUserStatusFilterProvider);
    return firstPage();
  }

  @override
  Future<PagedList<UserModel>> fetchPage(int page) => ref.read(adminRepositoryProvider).users(
        page: page,
        search: ref.read(adminSearchProvider),
        status: ref.read(adminUserStatusFilterProvider),
      );

  @override
  Object keyOf(UserModel item) => item.id;
}

/// Every product matching the admin search, a page at a time.
@Riverpod(keepAlive: true)
class AdminProducts extends _$AdminProducts with PagedListNotifier<ProductModel> {
  @override
  Future<PagedList<ProductModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminSearchProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ProductModel>> fetchPage(int page) =>
      ref.read(adminRepositoryProvider).products(page: page, search: ref.read(adminSearchProvider));

  @override
  Object keyOf(ProductModel item) => item.id;
}

/// Every order matching the admin search, a page at a time.
@Riverpod(keepAlive: true)
class AdminOrders extends _$AdminOrders with PagedListNotifier<OrderModel> {
  @override
  Future<PagedList<OrderModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(adminRepositoryProvider)
      ..watch(adminSearchProvider);
    return firstPage();
  }

  @override
  Future<PagedList<OrderModel>> fetchPage(int page) =>
      ref.read(adminRepositoryProvider).orders(page: page, search: ref.read(adminSearchProvider));

  @override
  Object keyOf(OrderModel item) => item.id;
}

class AdminMutationState {
  const AdminMutationState({
    this.isRunning = false,
    this.successSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final bool isRunning;
  final int successSerial;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class AdminMutation extends _$AdminMutation {
  @override
  AdminMutationState build() {
    ref.watch(sessionEpochProvider);
    return const AdminMutationState();
  }

  Future<void> setBanned(String userId, {required bool banned}) => _run(
        () => ref.read(adminRepositoryProvider).setBanned(userId, banned: banned),
      );

  Future<void> approveSeller(String userId) =>
      _run(() => ref.read(adminRepositoryProvider).approveSeller(userId));

  Future<void> deleteProduct(String productId) =>
      _run(() => ref.read(adminRepositoryProvider).deleteProduct(productId));

  Future<void> _run(Future<void> Function() request) async {
    if (state.isRunning) return;
    state = AdminMutationState(
      isRunning: true,
      successSerial: state.successSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await request();
      ref.invalidate(adminStatsProvider);
      ref.invalidate(adminUsersProvider);
      ref.invalidate(adminProductsProvider);
      ref.invalidate(adminOrdersProvider);
      state = AdminMutationState(
        successSerial: state.successSerial + 1,
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      state = AdminMutationState(
        successSerial: state.successSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}

void refreshAdmin(WidgetRef ref) {
  ref.invalidate(adminStatsProvider);
  ref.invalidate(adminUsersProvider);
  ref.invalidate(adminProductsProvider);
  ref.invalidate(adminOrdersProvider);
}
