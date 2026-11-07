import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/admin/data/repositories/admin_repository_impl.dart';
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

@Riverpod(keepAlive: true)
Future<List<UserModel>> adminUsers(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(adminRepositoryProvider).users();
}

@Riverpod(keepAlive: true)
Future<List<ProductModel>> adminProducts(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(adminRepositoryProvider).products();
}

@Riverpod(keepAlive: true)
Future<List<OrderModel>> adminOrders(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(adminRepositoryProvider).orders();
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
