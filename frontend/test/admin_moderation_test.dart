import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/responsive_fixtures.dart';

void main() {
  tearDown(() => AppLanguage.currentCode = 'en');

  group('AdminRepositoryImpl moderation', () {
    test('reads the nested support and refund pages with their filters', () async {
      final adapter = _Adapter((options) {
        final nested = {
          'data': {
            'items': [
              {'id': 'x1', 'subject': 'Late', 'order_id': 'o1', 'status': 'open'},
            ],
            'meta': {'page': 1, 'total': 3, 'has_next': true},
          },
        };
        return (200, nested);
      });
      final repository = AdminRepositoryImpl(_dio(adapter));

      final tickets = await repository.supportTickets(filter: AdminTicketFilter.inProgress);
      expect(tickets.items.single.subject, 'Late');
      expect((tickets.hasMore, tickets.total), (true, 3));
      expect(adapter.requests.last.uri.path, '/api/v1/admin/support/tickets');
      expect(adapter.requests.last.uri.queryParameters['status'], 'in_progress');

      final refunds = await repository.refundRequests();
      expect(refunds.items.single.orderId, 'o1');
      expect(adapter.requests.last.uri.queryParameters.containsKey('status'), isFalse);
    });

    test('sends each moderation action to its endpoint', () async {
      final adapter = _Adapter((_) => (200, {'data': <String, Object?>{}}));
      final repository = AdminRepositoryImpl(_dio(adapter));

      await repository.replyTicket('t1', 'On its way');
      await repository.updateTicket('t1', status: 'resolved', priority: 'high');
      await repository.resolveRefund('r1', AdminRefundDecision.reject, '  Outside the window ');
      await repository.recheckRefund('r1');
      await repository.removeQuestion('q1');
      await repository.cancelFlashSale('s1');

      expect(
        [for (final request in adapter.requests) '${request.method} ${request.uri.path}'],
        [
          'POST /api/v1/admin/support/tickets/t1/messages',
          'PUT /api/v1/admin/support/tickets/t1/status',
          'PUT /api/v1/admin/refund-requests/r1',
          'POST /api/v1/admin/refund-requests/r1/reconcile',
          'DELETE /api/v1/admin/questions/q1',
          'POST /api/v1/admin/flash-sales/s1/cancel',
        ],
      );
      expect(adapter.requests[0].data, {'message': 'On its way'});
      expect(adapter.requests[1].data, {'status': 'resolved', 'priority': 'high'});
      expect(adapter.requests[2].data, {'status': 'rejected', 'resolution': 'Outside the window'});
    });
  });

  testWidgets('admins reply to and update support tickets', (tester) async {
    final repository = _ModerationRepository();
    await _pump(tester, repository);
    await _openTab(tester, 'Support');

    expect(find.text('Parcel never arrived'), findsOneWidget);
    expect(find.textContaining('Customer: '), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.adminFilter('admin-ticket-filter', 1)));
    await tester.pumpAndSettle();
    expect(repository.ticketFilters.last, AdminTicketFilter.open);

    await tester.tap(find.byKey(AppWidgetKeys.adminTicketSend('t1')));
    await tester.pumpAndSettle();
    expect(find.text('Write a reply first.'), findsOneWidget);
    expect(repository.calls, isEmpty);

    await tester.enterText(
      find.byKey(AppWidgetKeys.adminTicketReply('t1')),
      'A replacement ships today.',
    );
    await tester.tap(find.byKey(AppWidgetKeys.adminTicketSend('t1')));
    await tester.pumpAndSettle();
    expect(repository.calls, ['reply t1 A replacement ships today.']);
    expect(find.text('Reply sent.'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.adminTicketStatus('t1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resolved').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AppWidgetKeys.adminTicketSave('t1')));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'update t1 resolved normal');
    expect(find.text('Ticket updated.'), findsOneWidget);
  });

  testWidgets('admins approve, reject and recheck refunds after confirming', (tester) async {
    final repository = _ModerationRepository();
    await _pump(tester, repository);
    await _openTab(tester, 'Refunds');

    expect(find.text('Order o1'), findsOneWidget);
    expect(find.textContaining('Risk 72'), findsOneWidget);
    expect(find.text('new_account'), findsOneWidget);

    await tester.enterText(find.byKey(AppWidgetKeys.adminRefundNote('r1')), 'Approved: damaged');
    await tester.tap(find.byKey(AppWidgetKeys.adminRefundApprove('r1')));
    await tester.pumpAndSettle();
    expect(find.text('Approve this refund?'), findsOneWidget);
    expect(find.textContaining('฿125.00'), findsWidgets);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty, reason: 'keeping it changes nothing');

    await tester.tap(find.byKey(AppWidgetKeys.adminRefundApprove('r1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Approve').last);
    await tester.pumpAndSettle();
    expect(repository.calls, ['approve r1 Approved: damaged']);
    expect(find.text('Refund approved. The provider is processing it.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(AppWidgetKeys.adminRefundRecheck('r2')));
    await tester.tap(find.byKey(AppWidgetKeys.adminRefundRecheck('r2')));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'recheck r2');
    expect(
      find.byKey(AppWidgetKeys.adminRefundApprove('r2')),
      findsNothing,
      reason: 'a refund already with the provider cannot be decided again',
    );

    repository.failNext = true;
    await tester.ensureVisible(find.byKey(AppWidgetKeys.adminRefundReject('r1')));
    await tester.tap(find.byKey(AppWidgetKeys.adminRefundReject('r1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reject').last);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget, reason: 'the refusal is explained');
    expect(repository.calls.where((call) => call.startsWith('reject')), isEmpty);
  });

  testWidgets('admins search and remove questions and cancel flash sales', (tester) async {
    final repository = _ModerationRepository();
    await _pump(tester, repository);
    await _openTab(tester, 'Questions');

    expect(find.text('Is it dimmable?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'lamp');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(repository.questionSearches.last, 'lamp');

    await tester.tap(find.byKey(AppWidgetKeys.adminRemoveQuestion('q1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['remove q1']);
    expect(find.text('Question removed.'), findsOneWidget);

    await _openTab(tester, 'Flash sales');
    expect(find.text('Running Sneakers'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.adminFilter('admin-flash-sale-filter', 3)));
    await tester.pumpAndSettle();
    expect(repository.saleFilters.last, AdminFlashSaleFilter.ended);
    await tester.tap(find.byKey(AppWidgetKeys.adminFilter('admin-flash-sale-filter', 0)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AppWidgetKeys.sellerCancelFlashSale('s1')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel sale'));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'cancel s1');
    expect(find.text('Flash sale cancelled.'), findsOneWidget);
  });

  testWidgets('moderation cards fit in Thai at 200% text on a narrow phone', (tester) async {
    final repository = _ModerationRepository();
    await _pump(tester, repository, language: 'th', size: const Size(360, 780), textScale: 2);
    for (final tab in ['ช่วยเหลือ', 'คืนเงิน', 'คำถาม', 'แฟลชเซล']) {
      await _openTab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
  });
}

Future<void> _pump(
  WidgetTester tester,
  _ModerationRepository repository, {
  String language = 'en',
  Size size = const Size(900, 1800),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  AppLanguage.currentCode = language;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        adminRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const AdminDashboardScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(of: find.byType(TabBar), matching: find.text(label));
  await tester.ensureVisible(tab);
  await tester.pumpAndSettle();
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

Dio _dio(HttpClientAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final (int, Object) Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = respond(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _ModerationRepository implements AdminRepository {
  final calls = <String>[];
  final ticketFilters = <AdminTicketFilter>[];
  final saleFilters = <AdminFlashSaleFilter>[];
  final questionSearches = <String>[];
  bool failNext = false;

  Future<void> _record(String call) async {
    if (failNext) {
      failNext = false;
      final options = RequestOptions(path: '/admin');
      throw DioException.badResponse(
        statusCode: 409,
        requestOptions: options,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: 409,
          data: {'error': 'This request changed meanwhile.', 'code': 'refund_state_conflict'},
        ),
      );
    }
    calls.add(call);
  }

  @override
  Future<Map<String, dynamic>> stats() async => {'total_users': 3};

  @override
  Future<PagedList<UserModel>> users({
    int page = 1,
    String search = '',
    AdminUserStatus status = AdminUserStatus.all,
  }) async =>
      const PagedList([]);

  @override
  Future<PagedList<ProductModel>> products({int page = 1, String search = ''}) async =>
      const PagedList([]);

  @override
  Future<PagedList<OrderModel>> orders({int page = 1, String search = ''}) async =>
      const PagedList([]);

  @override
  Future<void> setBanned(String userId, {required bool banned}) async {}

  @override
  Future<void> approveSeller(String userId) async {}

  @override
  Future<void> deleteProduct(String productId) async {}

  @override
  Future<PagedList<SupportTicketModel>> supportTickets({
    int page = 1,
    AdminTicketFilter filter = AdminTicketFilter.all,
  }) async {
    ticketFilters.add(filter);
    return PagedList([
      SupportTicketModel.fromJson({
        'id': 't1',
        'subject': 'Parcel never arrived',
        'category': 'order',
        'status': 'open',
        'priority': 'normal',
        'messages': [
          {'id': 'm1', 'author_role': 'customer', 'body': 'Tracking shows nothing since Monday.'},
        ],
      }),
    ]);
  }

  @override
  Future<void> replyTicket(String ticketId, String message) => _record('reply $ticketId $message');

  @override
  Future<void> updateTicket(String ticketId, {required String status, required String priority}) =>
      _record('update $ticketId $status $priority');

  @override
  Future<PagedList<RefundRequestModel>> refundRequests({
    int page = 1,
    AdminRefundFilter filter = AdminRefundFilter.all,
  }) async =>
      PagedList([
        RefundRequestModel.fromJson({
          'id': 'r1',
          'order_id': 'o1',
          'reason': 'Arrived broken',
          'status': 'manual_review',
          'risk_score': 72,
          'risk_signals': ['new_account'],
          'amount_satang': 12500,
        }),
        RefundRequestModel.fromJson({
          'id': 'r2',
          'order_id': 'o2',
          'reason': 'Wrong size',
          'status': 'approved_pending_provider',
          'risk_score': 10,
          'amount_satang': 39000,
          'provider_refund_id': 're_123',
          'provider_status': 'pending',
        }),
      ]);

  @override
  Future<void> resolveRefund(String refundId, AdminRefundDecision decision, String note) =>
      _record('${decision == AdminRefundDecision.approve ? 'approve' : 'reject'} $refundId $note');

  @override
  Future<void> recheckRefund(String refundId) => _record('recheck $refundId');

  @override
  Future<PagedList<ProductQuestionModel>> questions({int page = 1, String search = ''}) async {
    questionSearches.add(search);
    return PagedList([
      ProductQuestionModel.fromJson({
        'id': 'q1',
        'product_id': 'p1',
        'product_name': 'Desk Lamp',
        'customer_name': 'Ada',
        'question': 'Is it dimmable?',
        'created_at': '2026-12-06T00:00:00Z',
      }),
    ]);
  }

  @override
  Future<void> removeQuestion(String questionId) => _record('remove $questionId');

  @override
  Future<PagedList<FlashSaleModel>> flashSales({
    int page = 1,
    AdminFlashSaleFilter filter = AdminFlashSaleFilter.all,
  }) async {
    saleFilters.add(filter);
    return PagedList([
      FlashSaleModel.fromJson({
        'id': 's1',
        'product_id': 'p2',
        'product_name': 'Running Sneakers',
        'discount_percent': 20,
        'quantity_limit': 30,
        'remaining_units': 27,
        'per_customer_limit': 2,
        'starts_at': '2026-12-06T00:00:00Z',
        'ends_at': '2026-12-13T00:00:00Z',
        'status': 'active',
      }),
    ]);
  }

  @override
  Future<void> cancelFlashSale(String saleId) => _record('cancel $saleId');
}
