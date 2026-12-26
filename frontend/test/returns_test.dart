import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_photo_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:ecommerce_frontend/features/returns/data/repositories/return_repository_impl.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/presentation/providers/return_provider.dart';
import 'package:ecommerce_frontend/features/returns/presentation/screens/returns_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/return_fakes.dart';
import 'helpers/settle.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final data = options.path.endsWith('/returns') && options.method == 'GET'
        ? <Object?>[]
        : <String, Object?>{'id': 'r1', 'status': 'requested'};
    return .fromString(
      jsonEncode({'data': data, 'meta': <String, Object?>{}}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Picker implements ReviewPhotoPicker {
  const _Picker();

  @override
  Future<PickedReviewPhoto?> pick(BuildContext context) async =>
      (bytes: Uint8List(3), name: 'broken.jpg');
}

Future<void> _pump(WidgetTester tester, FakeReturns returns, {bool seller = false}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer.test(
    overrides: [
      appSettingsProvider.overrideWith(() => SettingsStub('en')),
      returnRepositoryProvider.overrideWithValue(returns),
      reviewPhotoPickerProvider.overrideWithValue(const _Picker()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReturnsScreen(seller: seller),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

void main() {
  test('models read the API and drafts follow its note rules', () {
    final parsed = returnRequest('r1', status: .shippedBack, kind: .exchange);
    expect(parsed.status, ReturnStatus.shippedBack);
    expect(parsed.status.isOpen, isTrue);
    expect(parsed.kind, ReturnKind.exchange);
    expect(ReturnStatus.refundRequested.isOpen, isFalse);
    expect(ReturnStatus.fromApi('nonsense'), ReturnStatus.requested);

    const damaged = ReturnDraft(kind: .refund, reason: .damaged);
    expect(damaged.valid, isTrue);
    expect(const ReturnDraft(kind: .refund, reason: .other).valid, isFalse);
    expect(
      const ReturnDraft(kind: .refund, reason: .other, note: 'The colour is wrong').valid,
      isTrue,
    );
  });

  test('the repository calls each endpoint', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;
    final returns = ReturnRepositoryImpl(dio);
    const parcel = ReturnParcel(carrier: ' Kerry ', tracking: ' K1 ');

    await returns.request('o1', const ReturnDraft(kind: .exchange, reason: .wrongItem));
    await returns.request(
      'o2',
      const ReturnDraft(
        kind: .refund,
        reason: .damaged,
        items: [ReturnItemChoice(productId: 'lamp', quantity: 1)],
      ),
    );
    await returns.sellerReturns(openOnly: true);
    await returns.shipBack('r1', parcel);
    await returns.approve('r1', ' Send to the shop ');
    await returns.receive('r1');
    await returns.shipReplacement('r1', parcel);
    await returns.restock('r1');
    await returns.addPhoto('r1', .fromList([1, 2]), 'broken.jpg');

    expect(
      [for (final request in adapter.requests) '${request.method} ${request.uri.path}'],
      [
        'POST /api/v1/orders/o1/returns',
        'POST /api/v1/orders/o2/returns',
        'GET /api/v1/seller/returns',
        'POST /api/v1/returns/r1/shipped',
        'POST /api/v1/seller/returns/r1/approve',
        'POST /api/v1/seller/returns/r1/received',
        'POST /api/v1/seller/returns/r1/replacement',
        'POST /api/v1/seller/returns/r1/restock',
        'POST /api/v1/returns/r1/photos',
      ],
    );
    expect(adapter.requests[0].data, {'kind': 'exchange', 'reason': 'wrong_item', 'note': ''});
    expect(adapter.requests[1].data, {
      'kind': 'refund',
      'reason': 'damaged',
      'note': '',
      'items': [
        {'product_id': 'lamp', 'variant_id': '', 'quantity': 1},
      ],
    });
    expect(adapter.requests[2].uri.queryParameters['status'], 'open');
    expect(adapter.requests[3].data, {'carrier': 'Kerry', 'tracking': 'K1'});
    expect(adapter.requests[4].data, {'note': 'Send to the shop'});
  });

  testWidgets('the customer cancels a waiting request and adds tracking to an approved one', (
    tester,
  ) async {
    final returns = FakeReturns([
      returnRequest('r1'),
      returnRequest('r2', status: .approved),
      returnRequest('r3', status: .refundRequested),
    ]);
    await _pump(tester, returns);

    expect(find.text('Waiting for the shop'), findsOneWidget);
    expect(find.text('Refund under review'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.returnAction('r3', 'cancel')), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r1', 'cancel')));
    await tester.pumpUntilSettled();
    expect(returns.calls, ['cancel r1']);

    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r2', 'ship-back')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await tester.pumpUntilSettled();
    expect(find.text('Enter the carrier and tracking number.'), findsNWidgets(2));
    await tester.enterText(find.byKey(AppWidgetKeys.returnCarrierField), 'Kerry');
    await tester.enterText(find.byKey(AppWidgetKeys.returnTrackingField), 'KER-1');
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await tester.pumpUntilSettled();
    expect(returns.calls, contains('ship r2 Kerry KER-1'));
    expect(find.text('Return updated.'), findsOneWidget);
  });

  testWidgets('the customer adds photos until there are three or the shop decided', (tester) async {
    final returns = FakeReturns([
      returnRequest('r1', photos: 2),
      returnRequest('r2', photos: 3),
      returnRequest('r3', status: .approved),
    ]);
    await _pump(tester, returns);

    expect(find.byType(ReviewPhotoStrip), findsNWidgets(2));
    expect(find.byKey(AppWidgetKeys.returnAction('r2', 'photo')), findsNothing);
    expect(find.byKey(AppWidgetKeys.returnAction('r3', 'photo')), findsNothing);
    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r1', 'photo')));
    await tester.pumpUntilSettled();
    expect(returns.calls, ['photo r1 broken.jpg 3']);
  });

  testWidgets('the shop sees the photos before it decides', (tester) async {
    await _pump(tester, FakeReturns([returnRequest('r1', photos: 1)]), seller: true);
    expect(find.byType(ReviewPhotoStrip), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.returnAction('r1', 'photo')), findsNothing);
  });

  testWidgets('the shop approves, declines with a reason, receives and ships a replacement', (
    tester,
  ) async {
    final returns = FakeReturns([
      returnRequest('r1'),
      returnRequest('r2', status: .shippedBack),
      returnRequest('r3', status: .received, kind: .exchange),
    ]);
    await _pump(tester, returns, seller: true);
    expect(returns.calls, ['list open=true']);
    expect(find.text('From Ada Customer'), findsNWidgets(3));

    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r1', 'reject')));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.returnSellerNoteField), 'No');
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await tester.pumpUntilSettled();
    expect(find.text('Give a reason of at least 10 characters.'), findsOneWidget);
    await tester.enterText(
      find.byKey(AppWidgetKeys.returnSellerNoteField),
      'Used items cannot be returned',
    );
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await tester.pumpUntilSettled();
    expect(returns.calls, contains('reject r1 Used items cannot be returned'));

    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r1', 'approve')));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.returnSellerNoteField), 'Send to 1 Shop Road');
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await tester.pumpUntilSettled();
    expect(returns.calls, contains('approve r1 Send to 1 Shop Road'));

    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r2', 'receive')));
    await tester.pumpUntilSettled();
    expect(returns.calls, contains('receive r2'));

    // The last step's message covers the bottom card until it times out.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpUntilSettled();
    final replacement = find.byKey(AppWidgetKeys.returnAction('r3', 'replacement'));
    await tester.ensureVisible(replacement);
    await tester.pumpUntilSettled();
    await tester.tap(replacement);
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.returnCarrierField), 'Flash');
    await tester.enterText(find.byKey(AppWidgetKeys.returnTrackingField), 'FL-2');
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await tester.pumpUntilSettled();
    expect(returns.calls, contains('replacement r3 Flash FL-2'));

    await tester.tap(find.text('All'));
    await tester.pumpUntilSettled();
    expect(returns.calls.last, 'list open=false');
  });

  test('only a received refund return can go back into stock, once', () {
    expect(returnRequest('r1', status: .refundRequested).canRestock, isTrue);
    final restocked = returnRequest(
      'r2',
      status: .refundRequested,
      restockedAt: '2026-12-11T03:00:00Z',
    );
    expect(restocked.restockedAt, isNotNull);
    expect(restocked.canRestock, isFalse);
    expect(returnRequest('r3', status: .received).canRestock, isFalse);
    expect(returnRequest('r4', status: .replacementShipped, kind: .exchange).canRestock, isFalse);
  });

  testWidgets('the shop confirms before putting a refund return back into stock', (tester) async {
    final returns = FakeReturns([
      returnRequest('r1', status: .refundRequested),
      returnRequest('r2', status: .refundRequested, restockedAt: '2026-12-11T03:00:00Z'),
    ]);
    await _pump(tester, returns, seller: true);
    await tester.tap(find.text('All'));
    await tester.pumpUntilSettled();

    expect(find.byKey(AppWidgetKeys.returnAction('r2', 'restock')), findsNothing);
    expect(find.text('Back in stock'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r1', 'restock')));
    await tester.pumpUntilSettled();
    expect(find.text('Put the items back in stock?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpUntilSettled();
    expect(returns.calls, isNot(contains('restock r1')));

    await tester.tap(find.byKey(AppWidgetKeys.returnAction('r1', 'restock')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await tester.pumpUntilSettled();
    expect(returns.calls, contains('restock r1'));
  });

  test('return notices open the side that has to act', () {
    AppNotificationModel notice(String event) => AppNotificationModel(
      id: 'n-$event',
      type: 'return_update',
      title: '',
      body: '',
      data: {'event': event, 'return_id': 'r1'},
      readAt: null,
      createdAt: null,
    );
    expect(notice('requested').opensShopReturns, isTrue);
    expect(notice('shipped_back').opensShopReturns, isTrue);
    expect(notice('approved').opensShopReturns, isFalse);
    expect(notice('replacement_shipped').opensShopReturns, isFalse);
  });
}
