import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/data/payment_presenter.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/order_detail_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/scroll_helpers.dart';
import 'helpers/settle.dart';

void main() {
  test('checkout status lists every order of the checkout', () {
    final status = CheckoutInventoryStatus.fromJson({
      'order_id': 'order-1',
      'order_ids': ['order-1', 'order-2'],
    });
    expect(status.orderIds, ['order-1', 'order-2']);
    expect(CheckoutInventoryStatus.fromJson({}).orderIds, isEmpty);
  });

  test('only a closed payment sheet counts as the customer choosing not to pay', () {
    const closed = StripeException(error: LocalizedErrorMessage(code: .Canceled));
    const failed = StripeException(error: LocalizedErrorMessage(code: .Failed));
    expect(isPaymentSheetCancelled(closed), isTrue);
    expect(isPaymentSheetCancelled(failed), isFalse);
    expect(isPaymentSheetCancelled(StateError('x')), isFalse);
  });

  testWidgets('paying again with the mock provider confirms and refreshes the order', (
    tester,
  ) async {
    final orders = _OrderRepositoryFake();
    final presenter = _PaymentPresenterFake();
    final cart = _CartRepositoryFake()..orders = orders;
    await _pump(tester, orders: orders, presenter: presenter, cart: cart);

    expect(find.text('Complete your payment'), findsOneWidget);
    await tapInList(tester, find.byKey(AppWidgetKeys.orderPayAgainButton));

    expect(orders.retries, ['order-1']);
    expect(presenter.presented.single.reference, 'mock_pi_checkout-1');
    expect(cart.confirmed, ['mock_pi_checkout-1']);
    expect(find.text('Payment submitted. This page updates when it is confirmed.'), findsOneWidget);
    expect(
      find.byKey(AppWidgetKeys.orderPayAgainButton),
      findsNothing,
      reason: 'a paid order has nothing left to pay',
    );
    await _unmount(tester);
  });

  testWidgets('closing the payment sheet keeps the order payable', (tester) async {
    final orders = _OrderRepositoryFake();
    final presenter = _PaymentPresenterFake()
      ..error = const StripeException(error: LocalizedErrorMessage(code: .Canceled));
    final cart = _CartRepositoryFake();
    orders.mockPayments = false;
    await _pump(tester, orders: orders, presenter: presenter, cart: cart);

    await tapInList(tester, find.byKey(AppWidgetKeys.orderPayAgainButton));

    expect(cart.confirmed, isEmpty);
    expect(
      find.text('Payment not completed. You can pay again before the reservation expires.'),
      findsOneWidget,
    );
    expect(find.byKey(AppWidgetKeys.orderPayAgainButton), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('cancelling warns about every order of the checkout', (tester) async {
    final orders = _OrderRepositoryFake()..checkoutOrders = ['order-1', 'order-2'];
    await _pump(tester, orders: orders);

    await tapInList(tester, find.byKey(AppWidgetKeys.orderCancelButton));
    expect(find.text('Cancel this order?'), findsOneWidget);
    expect(
      find.textContaining('This checkout created 2 orders from different shops.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(AppWidgetKeys.orderCancelConfirmButton));
    await tester.pumpUntilSettled();

    expect(orders.cancels, ['order-1']);
    expect(find.text('2 orders cancelled'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.orderCancelButton), findsNothing);
    expect(find.text('Cancelled'), findsWidgets);
    await _unmount(tester);
  });

  testWidgets('keeping the order closes the dialog without cancelling', (tester) async {
    final orders = _OrderRepositoryFake();
    await _pump(tester, orders: orders);

    await tapInList(tester, find.byKey(AppWidgetKeys.orderCancelButton));
    expect(
      find.textContaining('This checkout created'),
      findsNothing,
      reason: 'a single-order checkout needs no extra warning',
    );
    await tester.tap(find.text('Keep order'));
    await tester.pumpUntilSettled();

    expect(orders.cancels, isEmpty);
    expect(find.byKey(AppWidgetKeys.orderCancelButton), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a cancel refused while the payment is processing says why', (tester) async {
    final orders = _OrderRepositoryFake()
      ..cancelError = _conflict('payment_in_progress', 'payment is already being processed');
    await _pump(tester, orders: orders);

    await tapInList(tester, find.byKey(AppWidgetKeys.orderCancelButton));
    await tester.tap(find.byKey(AppWidgetKeys.orderCancelConfirmButton));
    await tester.pumpUntilSettled();

    expect(find.textContaining('Your payment is already being processed'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.orderCancelButton), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('an order that stopped awaiting payment is explained and reloaded', (tester) async {
    final orders = _OrderRepositoryFake()
      ..retryError = _conflict('order_not_pending', 'order is no longer awaiting payment');
    await _pump(tester, orders: orders);
    final loadsBefore = orders.detailLoads;

    await tapInList(tester, find.byKey(AppWidgetKeys.orderPayAgainButton));

    expect(find.textContaining('This order is no longer awaiting payment.'), findsOneWidget);
    expect(orders.detailLoads, greaterThan(loadsBefore));
    await _unmount(tester);
  });

  testWidgets('paying again while the provider is processing says so', (tester) async {
    final orders = _OrderRepositoryFake()
      ..retryError = _conflict('payment_in_progress', 'payment is already being processed');
    final presenter = _PaymentPresenterFake();
    await _pump(tester, orders: orders, presenter: presenter);

    await tapInList(tester, find.byKey(AppWidgetKeys.orderPayAgainButton));

    expect(
      find.text('Your payment is already being processed. This order updates when it completes.'),
      findsOneWidget,
    );
    expect(presenter.presented, isEmpty, reason: 'no second payment sheet');
    expect(find.byKey(AppWidgetKeys.orderPayAgainButton), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a paid order shows no unpaid actions', (tester) async {
    final orders = _OrderRepositoryFake()..status = ('paid', 'paid');
    await _pump(tester, orders: orders);

    expect(find.byKey(AppWidgetKeys.orderPayAgainButton), findsNothing);
    expect(find.byKey(AppWidgetKeys.orderCancelButton), findsNothing);
    await _unmount(tester);
  });

  testWidgets('the unpaid actions fit 320px in Thai at 200% text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final orders = _OrderRepositoryFake()..checkoutOrders = ['order-1', 'order-2'];
    await _pump(tester, orders: orders, language: 'th', textScale: 2);

    await revealInList(tester, find.byKey(AppWidgetKeys.orderCancelButton));
    expect(find.text('ชำระเงินตอนนี้'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(AppWidgetKeys.orderCancelButton));
    await tester.pumpUntilSettled();
    expect(find.textContaining('ทุกคำสั่งซื้อจะถูกยกเลิกพร้อมกัน'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('เก็บคำสั่งซื้อไว้'));
    await tester.pumpUntilSettled();
    await _unmount(tester);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required _OrderRepositoryFake orders,
  _PaymentPresenterFake? presenter,
  _CartRepositoryFake? cart,
  String language = 'en',
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        orderRepositoryProvider.overrideWithValue(orders),
        paymentPresenterProvider.overrideWithValue(presenter ?? _PaymentPresenterFake()),
        cartRepositoryProvider.overrideWithValue(cart ?? _CartRepositoryFake()),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: const OrderDetailScreen(id: 'order-1'),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

// The detail screen polls a pending order; unmounting disposes its timer.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

DioException _conflict(String code, String message) {
  final options = RequestOptions(path: '/orders/order-1');
  return .badResponse(
    statusCode: 409,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 409,
      data: {'error': message, 'code': code},
    ),
  );
}

class _OrderRepositoryFake implements OrderRepository {
  (String, String) status = ('pending_payment', 'pending');
  List<String> checkoutOrders = ['order-1'];
  bool mockPayments = true;
  DioException? retryError;
  DioException? cancelError;
  final retries = <String>[];
  final cancels = <String>[];
  int detailLoads = 0;

  void markPaid() => status = ('paid', 'paid');

  @override
  Future<PagedList<OrderModel>> list({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async => PagedList([await detail('order-1')]);

  @override
  Future<OrderModel> detail(String id) async {
    detailLoads++;
    final (orderStatus, paymentStatus) = status;
    return .fromJson({
      'id': id,
      'seller_name': 'Unpaid shop',
      'delivery_address': '1 Test Road',
      'total_satang': 39800,
      'status': orderStatus,
      'payment_status': paymentStatus,
      'items': [
        {'name': 'Desk lamp', 'quantity': 2, 'price_satang': 19900},
      ],
    });
  }

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async {
    final (_, paymentStatus) = status;
    return CheckoutInventoryStatus(
      checkoutId: 'checkout-1',
      orderId: orderId,
      orderIds: checkoutOrders,
      paymentStatus: paymentStatus,
      paymentProvider: 'mock',
      reservationStatus: paymentStatus == 'pending' ? 'reserved' : 'committed',
      expiresAt: null,
      updatedAt: .utc(2026),
      reservations: const [],
    );
  }

  @override
  Future<PaymentSession> retryPayment(String orderId) async {
    retries.add(orderId);
    if (retryError case final error?) {
      // A refusal for an order that moved on reloads its new state.
      if ((error.response?.data as Map?)?['code'] == 'order_not_pending') {
        status = ('cancelled', 'failed');
      }
      throw error;
    }
    return PaymentSession(
      provider: mockPayments ? 'mock' : 'stripe',
      clientSecret: 'secret',
      reference: 'mock_pi_checkout-1',
      status: 'pending',
      isMock: mockPayments,
    );
  }

  @override
  Future<List<String>> cancel(String orderId) async {
    cancels.add(orderId);
    if (cancelError case final error?) throw error;
    status = ('cancelled', 'failed');
    return checkoutOrders;
  }

  @override
  Future<Uint8List> receipt(String orderId, {required String language}) =>
      throw UnsupportedError('Unpaid orders have no receipt');
}

class _PaymentPresenterFake implements PaymentPresenter {
  final presented = <PaymentSession>[];
  Exception? error;

  @override
  Future<void> present(PaymentSession session) async {
    presented.add(session);
    if (error case final error?) throw error;
  }
}

class _CartRepositoryFake implements CartRepository {
  @override
  Future<CartModel> saveForLater(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> moveToCart(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> removeSaved(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<BuyAgainResult> buyAgain(String orderId) => throw UnsupportedError('not used');

  final confirmed = <String>[];
  _OrderRepositoryFake? orders;

  @override
  Future<void> confirmMockPayment(String reference) async {
    confirmed.add(reference);
    orders?.markPaid();
  }

  @override
  Future<CartModel> get() => throw UnsupportedError('not used');
  @override
  Future<CartModel> add(String productId, int quantity, {String? variantId}) =>
      throw UnsupportedError('not used');
  @override
  Future<CartModel> update(String productId, int quantity, {String? variantId}) =>
      throw UnsupportedError('not used');
  @override
  Future<CartModel> remove(String productId, {String? variantId}) =>
      throw UnsupportedError('not used');
  @override
  Future<CartModel> clear() => throw UnsupportedError('not used');
  @override
  Future<CheckoutResult> checkout(
    List<CartLineSelection> lines,
    String idempotencyKey, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
  }) => throw UnsupportedError('not used');
  @override
  Future<CheckoutResult> buyNow(
    String productId,
    int quantity,
    String idempotencyKey, {
    String? variantId,
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    String note = '',
  }) => throw UnsupportedError('not used');
}
