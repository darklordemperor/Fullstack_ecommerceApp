import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/data/repositories/order_repository_impl.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/order_detail_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/scroll_helpers.dart';
import 'helpers/settle.dart';

void main() {
  test('only paid and refunded orders have a receipt', () {
    OrderModel order(String paymentStatus) =>
        .fromJson({'id': 'o', 'payment_status': paymentStatus});
    expect(order('paid').hasReceipt, isTrue);
    expect(order('refunded').hasReceipt, isTrue);
    expect(order('pending').hasReceipt, isFalse);
    expect(order('failed').hasReceipt, isFalse);
    expect(receiptFileName('abc'), 'receipt-abc.pdf');
  });

  testWidgets('a paid order shares its PDF receipt in the app language', (tester) async {
    final orders = _ReceiptOrders();
    final share = _ShareFake();
    await _pump(tester, orders: orders, share: share, language: 'th');

    await tapInList(tester, find.byKey(AppWidgetKeys.orderReceiptButton));

    expect(orders.requested, [('order-1', 'th')]);
    expect(share.files.single.name, 'receipt-order-1.pdf');
    expect(share.files.single.mimeType, 'application/pdf');
    expect(share.files.single.bytes, orders.pdf);
  });

  testWidgets('an unpaid order offers no receipt', (tester) async {
    final orders = _ReceiptOrders()..paymentStatus = 'pending';
    await _pump(tester, orders: orders, share: _ShareFake());

    expect(find.byKey(AppWidgetKeys.orderReceiptButton), findsNothing);
    // The pending order polls; unmount to stop its timer.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('a refused receipt explains why', (tester) async {
    final orders = _ReceiptOrders()..error = _refusal();
    final share = _ShareFake();
    await _pump(tester, orders: orders, share: share);

    await tapInList(tester, find.byKey(AppWidgetKeys.orderReceiptButton));

    expect(share.files, isEmpty);
    expect(find.text('A receipt is available once the order is paid.'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byKey(AppWidgetKeys.orderReceiptButton)).onPressed,
      isNotNull,
      reason: 'the customer can try again',
    );
  });

  group('OrderRepositoryImpl.receipt', () {
    test('downloads the bytes with the language', () async {
      final adapter = _Adapter(status: 200, body: utf8.encode('%PDF-1.7 test'));
      final bytes = await OrderRepositoryImpl(_dio(adapter)).receipt('o1', language: 'th');
      expect(utf8.decode(bytes), '%PDF-1.7 test');
      expect(adapter.uris.single.path, '/api/v1/orders/o1/receipt');
      expect(adapter.uris.single.queryParameters, {'lang': 'th'});
    });

    test('decodes a refusal so its code reaches the error messages', () async {
      final adapter = _Adapter(
        status: 409,
        body: utf8.encode(jsonEncode({'error': 'unpaid', 'code': 'receipt_unavailable'})),
      );
      try {
        await OrderRepositoryImpl(_dio(adapter)).receipt('o1', language: 'en');
        fail('a 409 must throw');
      } on DioException catch (error) {
        expect(error.response?.data, containsPair('code', 'receipt_unavailable'));
        expect(
          friendlyError(error, lookupAppLocalizations(const Locale('en'))),
          'A receipt is available once the order is paid.',
        );
      }
    });
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required _ReceiptOrders orders,
  required _ShareFake share,
  String language = 'en',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        orderRepositoryProvider.overrideWithValue(orders),
        fileShareGatewayProvider.overrideWithValue(share),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const OrderDetailScreen(id: 'order-1'),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

DioException _refusal() {
  final options = RequestOptions(path: '/orders/order-1/receipt');
  return .badResponse(
    statusCode: 409,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 409,
      data: {'error': 'unpaid', 'code': 'receipt_unavailable'},
    ),
  );
}

Dio _dio(HttpClientAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;

class _Adapter implements HttpClientAdapter {
  _Adapter({required this.status, required this.body});

  final int status;
  final List<int> body;
  final uris = <Uri>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    uris.add(options.uri);
    return .fromBytes(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [status == 200 ? 'application/pdf' : 'application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _ReceiptOrders implements OrderRepository {
  String paymentStatus = 'paid';
  DioException? error;
  final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 receipt'));
  final requested = <(String, String)>[];

  @override
  Future<PagedList<OrderModel>> list({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async => PagedList([await detail('order-1')]);

  @override
  Future<OrderModel> detail(String id) async => .fromJson({
    'id': id,
    'seller_name': 'Receipt shop',
    'delivery_address': '1 Test Road',
    'total_satang': 19900,
    'status': paymentStatus == 'paid' ? 'paid' : 'pending_payment',
    'payment_status': paymentStatus,
    'items': [
      {'name': 'Desk lamp', 'quantity': 1, 'price_satang': 19900},
    ],
  });

  @override
  Future<void> confirmReceived(String orderId) => throw UnimplementedError();

  @override
  Future<void> changeAddress(String orderId, String addressId) => throw UnimplementedError();

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async =>
      .fromJson({'order_id': orderId, 'payment_status': paymentStatus});

  @override
  Future<PaymentSession> retryPayment(String orderId) => throw UnimplementedError();

  @override
  Future<List<String>> cancel(String orderId, {OrderCancelReason? reason}) =>
      throw UnimplementedError();

  @override
  Future<Uint8List> receipt(String orderId, {required String language}) async {
    requested.add((orderId, language));
    if (error case final error?) throw error;
    return pdf;
  }
}

class _ShareFake implements FileShareGateway {
  final files = <({String name, String mimeType, Uint8List bytes})>[];

  @override
  Future<ShareResult> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required Rect origin,
    String? subject,
  }) async {
    files.add((name: fileName, mimeType: mimeType, bytes: bytes));
    return const ShareResult('', .success);
  }
}
