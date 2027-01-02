import 'dart:async';
import 'dart:ui';

import 'package:ecommerce_frontend/core/lifecycle/shown_timer.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/data/payment_presenter.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/data/repositories/order_repository_impl.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'order_provider.g.dart';

@riverpod
OrderRepository orderRepository(Ref ref) {
  return OrderRepositoryImpl(ref.watch(dioProvider));
}

/// What a customer, or a shop, looks for in their orders.
@riverpod
class OrderListFilter extends _$OrderListFilter {
  @override
  OrderFilter build(OrderListSide side) {
    ref.watch(sessionEpochProvider);
    return const OrderFilter();
  }

  void search(String text) {
    final search = text.trim();
    if (search != state.search) state = OrderFilter(search: search, group: state.group);
  }

  void show(OrderStatusGroup group) => state = OrderFilter(search: state.search, group: group);

  void clear() => state = const OrderFilter();
}

/// The customer's orders, a page at a time. While a loaded order is still
/// active the pages up to it are re-fetched while they are on screen: every 12
/// seconds for a payment, 30 for a parcel. The list keeps its length.
@riverpod
class CustomerOrders extends _$CustomerOrders with PagedListNotifierMixin<OrderModel> {
  ShownTimer? _refreshTimer;

  @override
  Future<PagedList<OrderModel>> build() async {
    ref
      ..watch(sessionEpochProvider)
      ..watch(reconnectEpochProvider)
      ..watch(orderRepositoryProvider)
      ..watch(orderListFilterProvider(.customer));
    final first = await firstPage();
    // The timer belongs to what was just loaded; dispose cancels it.
    // ignore: flutter_skill_lints/build_calls_mutating_instance_method
    _scheduleRefresh(first);
    return first;
  }

  @override
  Future<PagedList<OrderModel>> fetchPage(int page) => ref
      .read(orderRepositoryProvider)
      .list(page: page, filter: ref.read(orderListFilterProvider(.customer)));

  @override
  Object keyOf(OrderModel item) => item.id;

  void _scheduleRefresh(PagedList<OrderModel> orders) {
    _refreshTimer?.cancel();
    final active = orders.items.where(_isActive);
    if (active.isEmpty) return;
    final delay = Duration(seconds: active.any(_isUnpaid) ? 12 : 30);
    _refreshTimer = ShownTimer(ref, delay, () => unawaited(_refresh()));
  }

  Future<void> _refresh() async {
    await reloadLoadedPages(stillChanging: _isActive);
    if (!ref.mounted) return;
    final current = state.value;
    if (current != null) _scheduleRefresh(current);
  }
}

@riverpod
class CustomerOrder extends _$CustomerOrder {
  @override
  Future<OrderModel> build(String id) async {
    ref
      ..watch(sessionEpochProvider)
      ..watch(reconnectEpochProvider);
    final order = await ref.read(orderRepositoryProvider).detail(id);
    // Closed while loading: a timer started now would outlive the provider.
    if (!ref.mounted) return order;
    if (_isActive(order)) {
      ShownTimer(ref, Duration(seconds: _isUnpaid(order) ? 5 : 30), () {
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

bool _isUnpaid(OrderModel order) => order.paymentStatus == 'pending';

bool _isActive(OrderModel order) {
  return order.status != 'delivered' && order.status != 'cancelled' && order.status != 'refunded';
}

enum UnpaidOrderAction { payAgain, cancel }

/// Sends one order to another address; its value says whether that runs.
/// Failures are rethrown for the screen to explain.
@riverpod
class OrderAddressChange extends _$OrderAddressChange {
  @override
  bool build(String orderId) => false;

  Future<void> change(String addressId) async {
    state = true;
    final link = ref.keepAlive();
    try {
      await ref.read(orderRepositoryProvider).changeAddress(orderId, addressId);
    } finally {
      if (ref.mounted) {
        // Also after a refusal: the order has moved on.
        ref.invalidate(customerOrderProvider(orderId));
        state = false;
      }
      link.close();
    }
  }
}

/// Confirms that one order arrived; its value says whether that runs.
/// Failures are rethrown for the screen to explain.
@riverpod
class OrderArrival extends _$OrderArrival {
  @override
  bool build(String orderId) => false;

  Future<void> confirm() async {
    state = true;
    final link = ref.keepAlive();
    try {
      await ref.read(orderRepositoryProvider).confirmReceived(orderId);
    } finally {
      if (ref.mounted) {
        // Also after a refusal: the order has moved on.
        ref
          ..invalidate(customerOrdersProvider)
          ..invalidate(customerOrderProvider(orderId));
        state = false;
      }
      link.close();
    }
  }
}

/// Outcome of paying again for an unpaid order.
enum PayAgainResult { paid, sheetClosed }

/// Pay-again and cancel for one unpaid order. Both act on every order of the
/// checkout that created it. The running action disables both buttons;
/// failures are rethrown for the screen to explain.
@riverpod
class UnpaidOrderActions extends _$UnpaidOrderActions {
  @override
  UnpaidOrderAction? build(String orderId) => null;

  Future<PayAgainResult> payAgain() async {
    state = .payAgain;
    // The order can turn paid and remove the screen's actions while the
    // payment sheet is open; keep this provider alive until the action ends.
    final link = ref.keepAlive();
    final orderSettled = ref.read(cartProvider.notifier).orderSettled;
    final payments = ref.read(cartRepositoryProvider);
    try {
      final session = await ref.read(orderRepositoryProvider).retryPayment(orderId);
      if (!await _presentPayment(session)) return .sheetClosed;
      if (session.isMock) {
        await payments.confirmMockPayment(session.reference);
      }
      orderSettled(orderId);
      return .paid;
    } finally {
      _finish();
      link.close();
    }
  }

  /// Shows the payment sheet; false when the customer closed it.
  Future<bool> _presentPayment(PaymentSession session) async {
    try {
      await ref.read(paymentPresenterProvider).present(session);
      return true;
    } on Exception catch (error) {
      if (isPaymentSheetCancelled(error)) return false;
      rethrow;
    }
  }

  /// Returns how many orders the cancel covered.
  Future<int> cancel(OrderCancelReason? reason) async {
    state = .cancel;
    final link = ref.keepAlive();
    try {
      final cancelled = await ref.read(orderRepositoryProvider).cancel(orderId, reason: reason);
      return cancelled.length;
    } finally {
      _finish();
      link.close();
    }
  }

  // Every outcome, including a refusal because the order changed meanwhile,
  // leaves the orders to reload from the server.
  void _finish() {
    if (!ref.mounted) return;
    ref
      ..invalidate(customerOrdersProvider)
      ..invalidate(customerOrderProvider)
      ..invalidate(customerCheckoutStatusProvider);
    state = null;
  }
}

/// Downloads an order's PDF receipt and hands it to the share sheet, where
/// the customer saves or sends it. The state is loading while it runs and
/// holds the last error.
@riverpod
class OrderReceiptDownloader extends _$OrderReceiptDownloader {
  @override
  Future<void> build(String orderId) async {}

  /// [language] is `en` or `th`: the receipt's labels and dates follow it.
  Future<void> downloadAndShare(Rect origin, {required String language}) async {
    state = const AsyncLoading();
    // The share sheet can outlive the screen; finish the download anyway.
    final link = ref.keepAlive();
    try {
      final result = await AsyncValue.guard(() async {
        final bytes = await ref.read(orderRepositoryProvider).receipt(orderId, language: language);
        if (!ref.mounted) return;
        await ref
            .read(fileShareGatewayProvider)
            .shareFile(
              fileName: receiptFileName(orderId),
              mimeType: 'application/pdf',
              bytes: bytes,
              origin: origin,
            );
      });
      if (ref.mounted) state = result;
    } finally {
      link.close();
    }
  }
}

/// `receipt-<order id>.pdf`, matching the API's attachment name.
String receiptFileName(String orderId) => 'receipt-$orderId.pdf';
