import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/seller_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/stock_forecast_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'seller_provider.g.dart';

@Riverpod(keepAlive: true)
SellerRepository sellerRepository(Ref ref) => SellerRepositoryImpl(ref.watch(dioProvider));

@Riverpod(keepAlive: true)
Future<Map<String, dynamic>> sellerStats(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(sellerRepositoryProvider).stats();
}

@Riverpod(keepAlive: true)
Future<SellerAnalyticsModel> sellerAnalytics(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(sellerRepositoryProvider).analytics();
}

/// Carriers whose parcels are followed automatically; the server decides.
@Riverpod(keepAlive: true)
Future<List<String>> parcelCarriers(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(sellerRepositoryProvider).parcelCarriers();
}

/// The signed-in seller's products, a page at a time.
@Riverpod(keepAlive: true)
class SellerProducts extends _$SellerProducts with PagedListNotifierMixin<ProductModel> {
  @override
  Future<PagedList<ProductModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(sellerRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ProductModel>> fetchPage(int page) =>
      ref.read(sellerRepositoryProvider).products(page: page);

  @override
  Object keyOf(ProductModel item) => item.id;
}

/// Orders for the signed-in seller's shop, a page at a time. Leaving them
/// forgets the search, so nobody comes back to a list that looks incomplete.
@riverpod
class SellerOrders extends _$SellerOrders with PagedListNotifierMixin<OrderModel> {
  @override
  Future<PagedList<OrderModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(sellerRepositoryProvider)
      ..watch(orderListFilterProvider(.shop));
    return firstPage();
  }

  @override
  Future<PagedList<OrderModel>> fetchPage(int page) => ref
      .read(sellerRepositoryProvider)
      .orders(page: page, filter: ref.read(orderListFilterProvider(.shop)));

  @override
  Object keyOf(OrderModel item) => item.id;
}

/// About how long the shop's products last, the first to run out first.
@riverpod
class SellerStockForecast extends _$SellerStockForecast
    with PagedListNotifierMixin<StockForecastModel> {
  @override
  Future<PagedList<StockForecastModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(sellerRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<StockForecastModel>> fetchPage(int page) =>
      ref.read(sellerRepositoryProvider).stockForecast(page: page);

  @override
  Object keyOf(StockForecastModel item) => (item.productId, item.variantId);
}

@Riverpod(keepAlive: true)
Future<List<SellerCouponModel>> sellerCoupons(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(sellerRepositoryProvider).coupons();
}

/// Customers waiting for each sold-out product, by product id. Reads the
/// first page, the most wanted products, which is what the product list
/// marks; a product left out has no badge.
@Riverpod(keepAlive: true)
Future<Map<String, int>> sellerRestockWaiting(Ref ref) async {
  ref.watch(sessionEpochProvider);
  final demand = await ref.watch(sellerRepositoryProvider).restockDemand();
  return {for (final item in demand.items) item.productId: item.waiting};
}

@Riverpod(keepAlive: true)
Future<InventoryMovementPage> sellerInventoryMovements(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(sellerRepositoryProvider).inventoryMovements();
}

class SellerFulfillmentState {
  const SellerFulfillmentState({
    this.updatingOrderId,
    this.successSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final String? updatingOrderId;
  final int successSerial;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class SellerFulfillment extends _$SellerFulfillment {
  @override
  SellerFulfillmentState build() {
    ref.watch(sessionEpochProvider);
    return const SellerFulfillmentState();
  }

  Future<void> update(
    String orderId,
    String status, {
    String? trackingCarrier,
    String? trackingNumber,
  }) => _change(
    orderId,
    (seller) => seller.updateFulfillment(
      orderId,
      status,
      trackingCarrier: trackingCarrier,
      trackingNumber: trackingNumber,
    ),
  );

  /// Cancels a paid order, or only its lines [items]; its customer is refunded.
  Future<void> cancel(
    String orderId,
    OrderCancelReason reason, {
    List<OrderItemModel> items = const [],
  }) => _change(orderId, (seller) => seller.cancelOrder(orderId, reason, items: items));

  Future<void> _change(
    String orderId,
    Future<void> Function(SellerRepository seller) change,
  ) async {
    if (state.updatingOrderId != null) return;
    state = SellerFulfillmentState(
      updatingOrderId: orderId,
      successSerial: state.successSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await change(ref.read(sellerRepositoryProvider));
      if (!ref.mounted) return;
      ref.invalidate(sellerOrdersProvider);
      ref.invalidate(sellerStatsProvider);
      ref.invalidate(sellerAnalyticsProvider);
      state = SellerFulfillmentState(
        successSerial: state.successSerial + 1,
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = SellerFulfillmentState(
        successSerial: state.successSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}

class SellerCouponMutationState {
  const SellerCouponMutationState({
    this.updatingCouponId,
    this.successSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final String? updatingCouponId;
  final int successSerial;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class SellerCouponMutation extends _$SellerCouponMutation {
  @override
  SellerCouponMutationState build() {
    ref.watch(sessionEpochProvider);
    return const SellerCouponMutationState();
  }

  Future<void> create(SellerCouponDraft draft) async {
    final repository = ref.read(sellerRepositoryProvider);
    await _run('create', () => repository.createCoupon(draft));
  }

  Future<void> updateStatus(String couponId, String status) async {
    final repository = ref.read(sellerRepositoryProvider);
    await _run(couponId, () => repository.updateCouponStatus(couponId, status));
  }

  Future<void> _run(String couponId, Future<SellerCouponModel> Function() action) async {
    if (state.updatingCouponId != null) return;
    state = SellerCouponMutationState(
      updatingCouponId: couponId,
      successSerial: state.successSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await action();
      if (!ref.mounted) return;
      ref.invalidate(sellerCouponsProvider);
      state = SellerCouponMutationState(
        successSerial: state.successSerial + 1,
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = SellerCouponMutationState(
        successSerial: state.successSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}

void refreshSeller(WidgetRef ref, {String? productId}) {
  ref.invalidate(sellerStatsProvider);
  ref.invalidate(sellerAnalyticsProvider);
  ref.invalidate(sellerProductsProvider);
  ref.invalidate(sellerOrdersProvider);
  ref.invalidate(sellerCouponsProvider);
  ref.invalidate(sellerInventoryMovementsProvider);
  ref.invalidate(productsProvider);
  if (productId != null && productId.isNotEmpty) {
    ref.invalidate(productDetailProvider(productId));
  }
}

/// The seller's own product for the edit form; a hidden one opens too.
@riverpod
Future<ProductModel> ownProduct(Ref ref, String id) => ref.read(productRepositoryProvider).own(id);
