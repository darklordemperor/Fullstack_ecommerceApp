import 'dart:async';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/order/data/repositories/order_repository_impl.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'order_provider.g.dart';

@riverpod
OrderRepository orderRepository(Ref ref) {
  return OrderRepositoryImpl(ref.watch(dioProvider));
}

@riverpod
class CustomerOrders extends _$CustomerOrders {
  Timer? _refreshTimer;

  @override
  Future<List<OrderModel>> build() async {
    ref.watch(sessionEpochProvider);
    ref.onDispose(() => _refreshTimer?.cancel());
    final orders = await ref.read(orderRepositoryProvider).list();
    if (orders.any(_isActive)) {
      _refreshTimer = Timer(const Duration(seconds: 12), ref.invalidateSelf);
    }
    return orders;
  }
}

@riverpod
class CustomerOrder extends _$CustomerOrder {
  Timer? _refreshTimer;

  @override
  Future<OrderModel> build(String id) async {
    ref.watch(sessionEpochProvider);
    ref.onDispose(() => _refreshTimer?.cancel());
    final order = await ref.read(orderRepositoryProvider).detail(id);
    if (_isActive(order)) {
      final delay = order.paymentStatus == 'pending'
          ? const Duration(seconds: 5)
          : const Duration(seconds: 12);
      _refreshTimer = Timer(delay, () {
        ref.invalidateSelf();
        ref.invalidate(customerCheckoutStatusProvider(id));
      });
    }
    return order;
  }
}

@riverpod
Future<CheckoutInventoryStatus> customerCheckoutStatus(Ref ref, String orderId) {
  ref.watch(sessionEpochProvider);
  return ref.watch(orderRepositoryProvider).checkoutStatus(orderId);
}

bool _isActive(OrderModel order) {
  return order.status != 'delivered' && order.status != 'cancelled' && order.status != 'refunded';
}
