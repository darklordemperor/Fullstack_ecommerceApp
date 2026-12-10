import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/payout/data/repositories/payout_repository_impl.dart';
import 'package:ecommerce_frontend/features/payout/domain/entities/payout_models.dart';
import 'package:ecommerce_frontend/features/payout/domain/repositories/payout_repository.dart';
import 'package:ecommerce_frontend/features/payout/presentation/providers/payout_provider.dart';
import 'package:ecommerce_frontend/features/payout/presentation/widgets/seller_payouts_tab.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';

void main() {
  tearDown(() => AppLanguage.currentCode = 'en');

  group('PayoutRepositoryImpl', () {
    test('reads the summary, ledger and a missing account, and saves one', () async {
      final adapter = _Adapter((options) {
        return switch ((options.method, options.uri.path)) {
          ('GET', '/api/v1/seller/payouts/summary') => {
              'data': {
                'pending_satang': 19000,
                'available_satang': -95000,
                'paid_out_satang': 190000,
                'commission_bps': 500,
                'hold_days': 7,
              },
            },
          ('GET', '/api/v1/seller/payouts/ledger') => {
              'data': [
                {
                  'id': 'e1',
                  'kind': 'payout',
                  'reference': 'BANK-1',
                  'net_satang': -95000,
                  'available_at': '2026-12-08T00:00:00Z',
                },
              ],
              'meta': {'page': 1, 'total': 1, 'has_next': false},
            },
          ('GET', '/api/v1/seller/payout-account') => {'data': null},
          _ => {
              'data': {
                'bank_name': 'SCB',
                'account_name': 'Shop',
                'account_number_masked': '••••7890',
              },
            },
        };
      });
      final repository = PayoutRepositoryImpl(
        Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter,
      );

      final summary = await repository.summary();
      expect((summary.availableSatang, summary.commissionBps, summary.holdDays), (-95000, 500, 7));
      final ledger = await repository.ledger();
      expect(ledger.items.single.reference, 'BANK-1');
      expect(adapter.requests[1].uri.queryParameters['page'], '1');
      expect(await repository.account(), isNull);
      final saved = await repository.saveAccount(
        const PayoutAccountDraft(
          bankName: ' SCB ',
          accountName: 'Shop',
          accountNumber: '1234567890',
        ),
      );
      expect(saved.accountNumberMasked, '••••7890');
      expect(adapter.requests.last.method, 'PUT');
      expect(adapter.requests.last.data, {
        'bank_name': 'SCB',
        'account_name': 'Shop',
        'account_number': '1234567890',
      });
    });
  });

  testWidgets('the tab shows totals and the ledger, and adds an account', (tester) async {
    final repository = _PayoutRepositoryFake();
    await _pump(tester, repository);

    expect(
      find.descendant(
        of: find.byKey(AppWidgetKeys.payoutAvailable),
        matching: find.text('฿950.00'),
      ),
      findsOneWidget,
    );
    expect(find.text('฿190.00'), findsOneWidget, reason: 'pending');
    expect(find.textContaining('5% commission on items'), findsOneWidget);
    expect(find.text('Sale · order #00000001'), findsOneWidget);
    expect(find.textContaining('commission ฿50.00'), findsOneWidget);
    expect(find.text('Payout · BANK-42'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.payoutOwed), findsNothing);
    expect(find.text('Add the bank account the marketplace pays you into.'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.payoutAccountEditButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(AppWidgetKeys.payoutBankField), 'K');
    await tester.enterText(find.byKey(AppWidgetKeys.payoutAccountNameField), 'Demo Shop');
    await tester.enterText(find.byKey(AppWidgetKeys.payoutAccountNumberField), '12ab');
    await tester.tap(find.byKey(AppWidgetKeys.payoutAccountSaveButton));
    await tester.pumpAndSettle();
    expect(find.text('Enter 2–80 characters'), findsOneWidget);
    expect(find.text('Enter 6–20 digits'), findsOneWidget);
    expect(repository.saved, isEmpty);

    await tester.enterText(find.byKey(AppWidgetKeys.payoutBankField), 'Kasikornbank');
    await tester.enterText(find.byKey(AppWidgetKeys.payoutAccountNumberField), '123-4-56789-0');
    await tester.tap(find.byKey(AppWidgetKeys.payoutAccountSaveButton));
    await tester.pumpAndSettle();
    expect(repository.saved.single.accountNumber, '1234567890');
    expect(find.text('Payout account saved.'), findsOneWidget);
    expect(find.text('Kasikornbank · Demo Shop · ••••7890'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
  });

  testWidgets('a negative balance explains what the seller owes', (tester) async {
    final repository = _PayoutRepositoryFake()..available = -95000;
    await _pump(tester, repository);
    expect(find.byKey(AppWidgetKeys.payoutOwed), findsOneWidget);
    expect(find.textContaining('You owe ฿950.00'), findsOneWidget);
  });

  testWidgets('the tab fits in Thai at 200% text on a narrow phone', (tester) async {
    final repository = _PayoutRepositoryFake()..available = -95000;
    await _pump(tester, repository, language: 'th', size: const Size(360, 900), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('พร้อมจ่าย'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _PayoutRepositoryFake repository, {
  String language = 'en',
  Size size = const Size(800, 1600),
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
        payoutRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: SellerPayoutsTab()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _PayoutRepositoryFake implements PayoutRepository {
  int available = 95000;
  PayoutAccountModel? stored;
  final saved = <PayoutAccountDraft>[];

  @override
  Future<PayoutSummaryModel> summary() async => PayoutSummaryModel(
        pendingSatang: 19000,
        availableSatang: available,
        paidOutSatang: 95000,
        commissionBps: 500,
        holdDays: 7,
      );

  @override
  Future<PagedList<LedgerEntryModel>> ledger({int page = 1}) async => PagedList([
        LedgerEntryModel(
          id: 'e2',
          kind: 'payout',
          orderId: null,
          reference: 'BANK-42',
          itemsSatang: 0,
          commissionSatang: 0,
          shippingSatang: 0,
          netSatang: -95000,
          availableAt: DateTime.utc(2026, 12, 8),
        ),
        LedgerEntryModel(
          id: 'e1',
          kind: 'sale',
          orderId: '6b1500000000000000000001',
          reference: null,
          itemsSatang: 100000,
          commissionSatang: 5000,
          shippingSatang: 0,
          netSatang: 95000,
          availableAt: DateTime.utc(2026, 12, 8),
        ),
      ]);

  @override
  Future<PayoutAccountModel?> account() async => stored;

  @override
  Future<PayoutAccountModel> saveAccount(PayoutAccountDraft draft) async {
    saved.add(draft);
    final number = draft.accountNumber;
    stored = PayoutAccountModel(
      bankName: draft.bankName,
      accountName: draft.accountName,
      accountNumberMasked: '••••${number.substring(number.length - 4)}',
    );
    return stored!;
  }
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final Map<String, Object?> Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(respond(options)),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
