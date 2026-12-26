import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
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

      final tickets = await repository.supportTickets(filter: .inProgress);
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
      await repository.resolveRefund('r1', .reject, '  Outside the window ');
      await repository.recheckRefund('r1');
      await repository.removeQuestion('q1');
      await repository.cancelFlashSale('s1');
      await repository.dismissReports(.question, 'q2');
      await repository.removeReview('r1', .personalInfo);
      await repository.removeReviewPhoto('r1', 'https://cdn/a.jpg', .spam);
      await repository.removeQuestion('q3', reason: .offensive);
      await repository.removeChatMessage('m1', .spam);
      await repository.removeShopNews('n1', .spam);
      await repository.removeReviewReply('r1', .spam);

      expect(
        [for (final request in adapter.requests) '${request.method} ${request.uri.path}'],
        [
          'POST /api/v1/admin/support/tickets/t1/messages',
          'PUT /api/v1/admin/support/tickets/t1/status',
          'PUT /api/v1/admin/refund-requests/r1',
          'POST /api/v1/admin/refund-requests/r1/reconcile',
          'DELETE /api/v1/admin/questions/q1',
          'POST /api/v1/admin/flash-sales/s1/cancel',
          'POST /api/v1/admin/reports/question/q2/dismiss',
          'DELETE /api/v1/admin/reviews/r1',
          'DELETE /api/v1/admin/reviews/r1/photos',
          'DELETE /api/v1/admin/questions/q3',
          'DELETE /api/v1/admin/chat-messages/m1',
          'DELETE /api/v1/admin/shop-news/n1',
          'DELETE /api/v1/admin/reviews/r1/reply',
        ],
      );
      expect(adapter.requests[10].uri.queryParameters, {'reason': 'spam'});
      expect(adapter.requests[4].uri.queryParameters, {'reason': 'other'});
      expect(adapter.requests[7].uri.queryParameters, {'reason': 'personal_info'});
      expect(adapter.requests[8].uri.queryParameters, {
        'url': 'https://cdn/a.jpg',
        'reason': 'spam',
      });
      expect(adapter.requests[9].uri.queryParameters, {'reason': 'offensive'});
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
    await tester.pumpUntilSettled();
    expect(repository.ticketFilters.last, AdminTicketFilter.open);

    await tester.tap(find.byKey(AppWidgetKeys.adminTicketSend('t1')));
    await tester.pumpUntilSettled();
    expect(find.text('Write a reply first.'), findsOneWidget);
    expect(repository.calls, isEmpty);

    await tester.enterText(
      find.byKey(AppWidgetKeys.adminTicketReply('t1')),
      'A replacement ships today.',
    );
    await tester.tap(find.byKey(AppWidgetKeys.adminTicketSend('t1')));
    await tester.pumpUntilSettled();
    expect(repository.calls, ['reply t1 A replacement ships today.']);
    expect(find.text('Reply sent.'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.adminTicketStatus('t1')));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Resolved').last);
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.adminTicketSave('t1')));
    await tester.pumpUntilSettled();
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
    await tester.pumpUntilSettled();
    expect(find.text('Approve this refund?'), findsOneWidget);
    expect(find.textContaining('฿125.00'), findsWidgets);
    await tester.tap(find.text('Keep it'));
    await tester.pumpUntilSettled();
    expect(repository.calls, isEmpty, reason: 'keeping it changes nothing');

    await tester.tap(find.byKey(AppWidgetKeys.adminRefundApprove('r1')));
    await tester.pumpUntilSettled();
    await tester.tap(find.widgetWithText(FilledButton, 'Approve').last);
    await tester.pumpUntilSettled();
    expect(repository.calls, ['approve r1 Approved: damaged']);
    expect(find.text('Refund approved. The provider is processing it.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(AppWidgetKeys.adminRefundRecheck('r2')));
    await tester.tap(find.byKey(AppWidgetKeys.adminRefundRecheck('r2')));
    await tester.pumpUntilSettled();
    expect(repository.calls.last, 'recheck r2');
    expect(
      find.byKey(AppWidgetKeys.adminRefundApprove('r2')),
      findsNothing,
      reason: 'a refund already with the provider cannot be decided again',
    );

    repository.failNext = true;
    await tester.ensureVisible(find.byKey(AppWidgetKeys.adminRefundReject('r1')));
    await tester.tap(find.byKey(AppWidgetKeys.adminRefundReject('r1')));
    await tester.pumpUntilSettled();
    await tester.tap(find.widgetWithText(FilledButton, 'Reject').last);
    await tester.pumpUntilSettled();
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
    await tester.pumpUntilSettled();
    expect(repository.questionSearches.last, 'lamp');

    await tester.tap(find.byKey(AppWidgetKeys.adminRemoveQuestion('q1')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.reportReason('spam')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.adminRemovalConfirm));
    await tester.pumpUntilSettled();
    expect(repository.calls, ['remove q1 spam']);
    expect(find.text('Question removed.'), findsOneWidget);

    await _openTab(tester, 'Flash sales');
    expect(find.text('Running Sneakers'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.adminFilter('admin-flash-sale-filter', 3)));
    await tester.pumpUntilSettled();
    expect(repository.saleFilters.last, AdminFlashSaleFilter.ended);
    await tester.tap(find.byKey(AppWidgetKeys.adminFilter('admin-flash-sale-filter', 0)));
    await tester.pumpUntilSettled();

    await tester.tap(find.byKey(AppWidgetKeys.sellerCancelFlashSale('s1')));
    await tester.pumpUntilSettled();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel sale'));
    await tester.pumpUntilSettled();
    expect(repository.calls.last, 'cancel s1');
    expect(find.text('Flash sale cancelled.'), findsOneWidget);
  });

  testWidgets('admins work the report queue: dismiss, remove a photo, remove a review', (
    tester,
  ) async {
    final repository = _ModerationRepository();
    await _pump(tester, repository);
    await _openTab(tester, 'Reports');

    expect(find.text('Review · Desk Lamp'), findsOneWidget);
    expect(find.text('★ Call me'), findsOneWidget);
    expect(find.text('By Ada'), findsOneWidget);
    expect(
      find.text('3 reports: 2 × Personal information · 1 × Spam or advertising'),
      findsOneWidget,
    );
    expect(find.text('“A phone number in the review”'), findsOneWidget);
    expect(find.text('Question · Desk Lamp'), findsOneWidget);
    expect(find.text('Already removed.'), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.adminDismissReport('q9')));
    await tester.pumpUntilSettled();
    expect(repository.calls.last, 'dismiss question q9');
    expect(find.text('Reports dismissed; the content stays.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(AppWidgetKeys.adminRemoveReviewPhoto('r1', 0)));
    await tester.tap(find.byKey(AppWidgetKeys.adminRemoveReviewPhoto('r1', 0)));
    await tester.pumpUntilSettled();
    // The top reported reason is chosen first; keeping it closes the dialog.
    await tester.tap(find.text('Keep it'));
    await tester.pumpUntilSettled();
    expect(repository.calls.last, 'dismiss question q9');
    await tester.tap(find.byKey(AppWidgetKeys.adminRemoveReviewPhoto('r1', 0)));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.adminRemovalConfirm));
    await tester.pumpUntilSettled();
    expect(repository.calls.last, 'remove photo r1 https://cdn/a.jpg personal_info');
    expect(find.text('Photo removed.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(AppWidgetKeys.adminRemoveReported('r1')));
    await tester.tap(find.byKey(AppWidgetKeys.adminRemoveReported('r1')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.reportReason('offensive')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.adminRemovalConfirm));
    await tester.pumpUntilSettled();
    expect(repository.calls.last, 'remove review r1 offensive');
    expect(find.text('Review removed.'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.adminFilter('admin-report-filter', 2)));
    await tester.pumpUntilSettled();
    expect(repository.reportFilters.last, AdminReportFilter.actioned);
    expect(find.byKey(AppWidgetKeys.adminDismissReport('q9')), findsNothing);
  });

  testWidgets('moderation cards fit in Thai at 200% text on a narrow phone', (tester) async {
    final repository = _ModerationRepository();
    await _pump(tester, repository, language: 'th', size: const Size(360, 780), textScale: 2);
    for (final tab in ['ช่วยเหลือ', 'คืนเงิน', 'คำถาม', 'รายงาน', 'แฟลชเซล', 'การคืนสินค้า']) {
      await _openTab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('admins read every shop\'s returns, open first, without actions', (tester) async {
    final repository = _ModerationRepository();
    await _pump(tester, repository);
    await _openTab(tester, 'Returns');

    expect(repository.returnFilters, [AdminReturnFilter.open]);
    final card = find.byKey(AppWidgetKeys.adminReturnCard('rt1'));
    expect(card, findsOneWidget);
    expect(find.text('Order #abcd1234 · ฿1,250.00'), findsOneWidget);
    expect(find.text('Ada → Lamp Shop'), findsOneWidget);
    expect(find.text('Flash FL-1'), findsOneWidget);
    expect(find.text('On its way back'), findsOneWidget);
    expect(find.descendant(of: card, matching: find.byType(ButtonStyleButton)), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.adminFilter('admin-return-filter', 1)));
    await tester.pumpUntilSettled();
    expect(repository.returnFilters.last, AdminReturnFilter.closed);
    expect(find.byKey(AppWidgetKeys.adminReturnCard('rt2')), findsOneWidget);
    expect(find.text('Refund under review'), findsOneWidget);
    expect(find.text('Back in stock'), findsOneWidget);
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
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: const AdminDashboardScreen(),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(of: find.byType(TabBar), matching: find.text(label));
  await tester.ensureVisible(tab);
  await tester.pumpUntilSettled();
  await tester.tap(tab);
  await tester.pumpUntilSettled();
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
    return .fromString(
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
  final reportFilters = <AdminReportFilter>[];
  final returnFilters = <AdminReturnFilter>[];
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
    AdminUserStatus status = .all,
  }) async => const PagedList([]);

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
    AdminTicketFilter filter = .all,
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
    AdminRefundFilter filter = .all,
  }) async => PagedList([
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
      _record('${decision == .approve ? 'approve' : 'reject'} $refundId $note');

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
  Future<void> removeQuestion(String questionId, {ContentReportReason reason = .other}) =>
      _record('remove $questionId ${reason.apiValue}');

  @override
  Future<PagedList<ReturnRequestModel>> returns({
    int page = 1,
    AdminReturnFilter filter = .open,
  }) async {
    returnFilters.add(filter);
    final open = filter != .closed;
    return PagedList([
      ReturnRequestModel.fromJson({
        'id': open ? 'rt1' : 'rt2',
        'order_id': 'order-0000abcd1234',
        'shop_name': 'Lamp Shop',
        'customer_name': 'Ada',
        'kind': 'refund',
        'reason': 'damaged',
        'note': 'Cracked shade',
        'status': open ? 'shipped_back' : 'refund_requested',
        'return_carrier': 'Flash',
        'return_tracking': 'FL-1',
        'order_total_satang': 125000,
        'refund_satang': 125000,
        if (!open) 'restocked_at': '2026-12-10T08:00:00Z',
      }),
    ]);
  }

  @override
  Future<PagedList<ReportedContentModel>> reports({
    int page = 1,
    AdminReportFilter filter = .open,
  }) async {
    reportFilters.add(filter);
    return PagedList([
      ReportedContentModel.fromJson({
        'target_type': 'review',
        'target_id': 'r1',
        'product_id': 'p1',
        'product_name': 'Desk Lamp',
        'content_missing': false,
        'author_name': 'Ada',
        'title': 'Call me',
        'rating': 1,
        'text': 'Phone 081 234 5678 for a cheaper lamp.',
        'photos': [
          {'url': 'https://cdn/a.jpg', 'thumbnail_url': 'https://cdn/a-thumb.jpg'},
        ],
        'status': filter.apiValue,
        'report_count': 3,
        'reasons': {'personal_info': 2, 'spam': 1},
        'notes': ['A phone number in the review'],
        'last_reported_at': '2026-12-09T03:00:00Z',
      }),
      ReportedContentModel.fromJson({
        'target_type': 'question',
        'target_id': 'q9',
        'product_id': 'p1',
        'product_name': 'Desk Lamp',
        'author_name': 'Bo',
        'text': 'Is there a cheaper shop nearby?',
        'answer': 'Please buy here.',
        'photos': <Object?>[],
        'status': filter.apiValue,
        'report_count': 1,
        'reasons': {'off_topic': 1},
        'notes': <Object?>[],
      }),
    ]);
  }

  @override
  Future<void> dismissReports(ContentReportTarget target, String targetId) =>
      _record('dismiss ${target.apiValue} $targetId');

  @override
  Future<void> removeReview(String reviewId, ContentReportReason reason) =>
      _record('remove review $reviewId ${reason.apiValue}');

  @override
  Future<void> removeReviewPhoto(String reviewId, String url, ContentReportReason reason) =>
      _record('remove photo $reviewId $url ${reason.apiValue}');

  @override
  Future<void> removeReviewReply(String reviewId, ContentReportReason reason) =>
      _record('remove reply $reviewId ${reason.apiValue}');

  @override
  Future<void> removeShopNews(String newsId, ContentReportReason reason) =>
      _record('remove shop news $newsId ${reason.apiValue}');

  @override
  Future<void> removeChatMessage(String messageId, ContentReportReason reason) =>
      _record('remove chat message $messageId ${reason.apiValue}');

  @override
  Future<PagedList<FlashSaleModel>> flashSales({
    int page = 1,
    AdminFlashSaleFilter filter = .all,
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
