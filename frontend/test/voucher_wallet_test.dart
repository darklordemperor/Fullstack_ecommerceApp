import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/providers/voucher_provider.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/screens/voucher_wallet_screen.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/widgets/save_voucher_button.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';
import 'helpers/voucher_fakes.dart';

void main() {
  Future<FakeVoucherRepository> pump(
    WidgetTester tester,
    Widget child, {
    List<WalletVoucher> vouchers = const [],
    String language = 'en',
    double textScale = 1,
  }) async {
    final repository = FakeVoucherRepository(vouchers: vouchers);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [voucherRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
            child: child!,
          ),
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    return repository;
  }

  testWidgets('the wallet tells what each voucher is good for', (tester) async {
    await pump(
      tester,
      const VoucherWalletScreen(),
      vouchers: [
        walletVoucher('SOON', left: const Duration(days: 2)),
        walletVoucher('REWARD', reward: true),
        walletVoucher('OLD', state: 'used'),
      ],
    );

    Finder inCard(String code, Finder finder) =>
        find.descendant(of: find.byKey(AppWidgetKeys.walletVoucher(code)), matching: finder);
    expect(inCard('SOON', find.textContaining('Ends soon')), findsOneWidget);
    expect(inCard('SOON', find.text('20% off')), findsOneWidget);
    expect(inCard('SOON', find.textContaining('Spend at least')), findsOneWidget);
    expect(inCard('REWARD', find.textContaining('Until')), findsOneWidget);
    expect(inCard('REWARD', find.byType(IconButton)), findsNothing, reason: 'rewards stay');
    expect(inCard('OLD', find.text('Used')), findsOneWidget);

    await tester.tap(inCard('SOON', find.byType(IconButton)));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.walletVoucher('SOON')), findsNothing);
  });

  testWidgets('an empty wallet says where vouchers come from', (tester) async {
    await pump(tester, const VoucherWalletScreen());
    expect(find.text('No vouchers saved'), findsOneWidget);
  });

  testWidgets('a voucher is saved, and a full wallet says so', (tester) async {
    final repository = await pump(tester, const SaveVoucherButton(voucherId: 'NEW'));
    final button = find.byKey(AppWidgetKeys.saveVoucher('NEW'));
    repository.failure = DioException(
      requestOptions: RequestOptions(),
      type: .badResponse,
      response: Response(
        requestOptions: RequestOptions(),
        statusCode: 409,
        data: {'code': 'voucher_wallet_full'},
      ),
    );
    await tester.tap(button);
    await tester.pumpUntilSettled();
    expect(find.textContaining('up to 50 vouchers'), findsOneWidget);
    expect(repository.vouchers, isEmpty);

    repository.failure = null;
    await tester.tap(button);
    await tester.pumpUntilSettled();
    expect(repository.vouchers.single.voucher.code, 'NEW');
    expect(tester.widget<IconButton>(button).isSelected, isTrue);
  });

  testWidgets('the wallet fits a narrow Thai screen at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(
      tester,
      const VoucherWalletScreen(),
      vouchers: [walletVoucher('SOON', left: const Duration(hours: 5))],
      language: 'th',
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.textContaining('ใกล้หมดอายุ'), findsOneWidget);
  });
}
