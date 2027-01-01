import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  group('apiPagedList', () {
    Response<Object?> response(Map<String, Object?> body) => Response<Object?>(
      requestOptions: RequestOptions(path: '/orders'),
      data: body,
    );

    test('reads items and meta', () {
      final page = apiPagedList(
        response({
          'data': [
            {'id': 'order-1'},
          ],
          'meta': {'page': 2, 'limit': 1, 'total': 3, 'has_next': true},
        }),
        OrderModel.fromJson,
      );
      expect(page.items.single.id, 'order-1');
      expect(page.page, 2);
      expect(page.hasMore, isTrue);
      expect(page.total, 3);
    });

    test('treats a response without meta as one complete page', () {
      final page = apiPagedList(
        response({
          'data': [
            {'id': 'order-1'},
            {'id': 'order-2'},
          ],
        }),
        OrderModel.fromJson,
      );
      expect(page.items, hasLength(2));
      expect(page.hasMore, isFalse);
      expect(page.total, 2);
    });

    test('asks for the configured page size', () {
      expect(listPageQuery(3), {'page': 3, 'limit': 20});
    });
  });

  test('append keeps order and drops items repeated across pages', () {
    final first = PagedList([_order(1), _order(2)], hasMore: true, total: 4);
    final next = PagedList([_order(2), _order(3)], page: 2, total: 4);
    final merged = first.append(next, (order) => order.id);
    expect(merged.items.map((order) => order.id), ['order-1', 'order-2', 'order-3']);
    expect(merged.page, 2);
    expect(merged.hasMore, isFalse);
  });

  group('CustomerOrders paging', () {
    late _PagedOrderRepository repository;
    late ProviderContainer container;

    setUp(() {
      repository = _PagedOrderRepository(pages: 3, perPage: 2);
      container = ProviderContainer(
        overrides: [orderRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
    });

    test('loads the first page, then appends the next ones', () async {
      final sub = container.listen(customerOrdersProvider, (_, _) {});
      addTearDown(sub.close);

      PagedList<OrderModel> list = await container.read(customerOrdersProvider.future);
      expect(list.items.map((order) => order.id), ['order-1', 'order-2']);
      expect(list.hasMore, isTrue);

      await container.read(customerOrdersProvider.notifier).loadMore();
      await container.read(customerOrdersProvider.notifier).loadMore();
      list = container.read(customerOrdersProvider).requireValue;
      expect(list.items, hasLength(6));
      expect(list.page, 3);
      expect(list.hasMore, isFalse);
      expect(repository.requested, [1, 2, 3]);

      // Nothing left: no further request.
      await container.read(customerOrdersProvider.notifier).loadMore();
      expect(repository.requested, hasLength(3), reason: 'nothing left: no further request');
    });

    test('a failed page keeps the loaded items and can be retried', () async {
      final sub = container.listen(customerOrdersProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(customerOrdersProvider.future);

      repository.failNext = true;
      await container.read(customerOrdersProvider.notifier).loadMore();
      PagedList<OrderModel> list = container.read(customerOrdersProvider).requireValue;
      expect(list.items, hasLength(2));
      expect(list.loadMoreFailed, isTrue);
      expect(list.loadingMore, isFalse);

      await container.read(customerOrdersProvider.notifier).loadMore();
      list = container.read(customerOrdersProvider).requireValue;
      expect(list.items, hasLength(4));
      expect(list.loadMoreFailed, isFalse);
    });

    test('a background refresh re-fetches the pages up to the last changing order', () async {
      final sub = container.listen(customerOrdersProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(customerOrdersProvider.future);
      await container.read(customerOrdersProvider.notifier).loadMore();

      final orders = container.read(customerOrdersProvider.notifier);
      await orders.reloadLoadedPages(stillChanging: (order) => order.id == 'order-3');
      expect(repository.requested, [1, 2, 1, 2]);

      await orders.reloadLoadedPages(stillChanging: (order) => order.id == 'order-1');
      expect(repository.requested, [1, 2, 1, 2, 1]);
      final list = container.read(customerOrdersProvider).requireValue;
      expect(list.items.map((order) => order.id), ['order-1', 'order-2', 'order-3', 'order-4']);
      expect(list.page, 2);
      expect(list.hasMore, isTrue);
    });

    test('a page that arrives after a refresh is dropped', () async {
      final sub = container.listen(customerOrdersProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(customerOrdersProvider.future);

      final gate = Completer<void>();
      repository.hold = gate;
      final loading = container.read(customerOrdersProvider.notifier).loadMore();
      expect(container.read(customerOrdersProvider).requireValue.loadingMore, isTrue);

      repository.hold = null;
      container.invalidate(customerOrdersProvider);
      final refreshed = await container.read(customerOrdersProvider.future);
      gate.complete();
      await loading;

      expect(container.read(customerOrdersProvider).requireValue, same(refreshed));
      expect(refreshed.items, hasLength(2));
    });
  });

  testWidgets('orders screen loads more from the end of the list', (tester) async {
    final repository = _PagedOrderRepository(pages: 2, perPage: 2);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderRepositoryProvider.overrideWithValue(repository),
          appSettingsProvider.overrideWith(() => SettingsStub('en')),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OrdersScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    expect(find.text('TH1'), findsOneWidget, reason: 'no "null:" for a missing carrier');
    expect(find.text('#order-2'), findsOneWidget);
    expect(find.text('#order-3'), findsNothing);
    final list = find
        .descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.byKey(AppWidgetKeys.loadMoreButton),
      200,
      scrollable: list,
    );
    await tester.tap(find.byKey(AppWidgetKeys.loadMoreButton));
    await tester.pumpUntilSettled();

    await tester.scrollUntilVisible(find.text('#order-4'), 200, scrollable: list);
    expect(find.text('#order-4'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.loadMoreButton), findsNothing);
    expect(repository.requested, [1, 2]);
  });
}

/// Its parcel has a number but no carrier.
OrderModel _order(int n) =>
    .fromJson({'id': 'order-$n', 'status': 'delivered', 'tracking_number': 'TH$n'});

/// Serves delivered orders in fixed pages, so no background refresh starts.
class _PagedOrderRepository implements OrderRepository {
  _PagedOrderRepository({required this.pages, required this.perPage});

  final int pages;
  final int perPage;
  final requested = <int>[];
  bool failNext = false;
  Completer<void>? hold;

  @override
  Future<PagedList<OrderModel>> list({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async {
    requested.add(page);
    final wait = hold;
    if (wait != null) await wait.future;
    if (failNext) {
      failNext = false;
      throw DioException(requestOptions: RequestOptions(path: '/orders'));
    }
    final first = (page - 1) * perPage + 1;
    return PagedList(
      [for (int n = first; n < first + perPage; n++) _order(n)],
      page: page,
      hasMore: page < pages,
      total: pages * perPage,
    );
  }

  @override
  Future<OrderModel> detail(String id) => throw UnimplementedError();

  @override
  Future<void> confirmReceived(String orderId) => throw UnimplementedError();

  @override
  Future<void> changeAddress(String orderId, String addressId) => throw UnimplementedError();

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) => throw UnimplementedError();

  @override
  Future<PaymentSession> retryPayment(String orderId) => throw UnimplementedError();

  @override
  Future<List<String>> cancel(String orderId, {OrderCancelReason? reason}) =>
      throw UnimplementedError();

  @override
  Future<Uint8List> receipt(String orderId, {required String language}) =>
      throw UnimplementedError();
}
