import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/widgets/voucher_suggestion_row.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  final suggestion = VoucherSuggestion.fromJson({
    'voucher': {
      'id': 'v1',
      'code': 'SAVE20',
      'discount_type': 'percent',
      'discount_value': 20,
      'shop_name': 'Mug shop',
      'state': 'ready',
    },
    'discount_satang': 10000,
  });

  Future<List<(String, String)>> pump(
    WidgetTester tester, {
    VoucherSuggestion? suggested,
    String language = 'en',
    double textScale = 1,
  }) async {
    final applied = <(String, String)>[];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: CheckoutCouponSection(
                subtotalSatang: 50000,
                canApply: true,
                suggestion: suggested,
                onApply: (seller, platform) => applied.add((seller, platform)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    return applied;
  }

  testWidgets('checkout applies the suggested voucher with one tap', (tester) async {
    final applied = await pump(tester, suggested: suggestion);
    expect(find.textContaining('100.00 with your voucher from Mug shop'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.checkoutUseVoucher));
    await tester.pumpUntilSettled();
    expect(applied, [('SAVE20', '')]);
  });

  testWidgets('without a fitting voucher checkout suggests nothing', (tester) async {
    await pump(tester);
    expect(find.byType(VoucherSuggestionRow), findsNothing);
  });

  testWidgets('the suggestion fits a narrow Thai screen at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, suggested: suggestion, language: 'th', textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('ใช้คูปอง'), findsOneWidget);
  });
}
