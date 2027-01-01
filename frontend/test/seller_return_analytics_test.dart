import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_analytics_tab.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

final _analytics = SellerAnalyticsModel.fromJson({
  'units_returned': 4,
  'return_products': [
    {
      'product_id': 'lamp',
      'name': 'Desk Lamp',
      'units_sold': 40,
      'units_returned': 3,
      'return_rate_bps': 750,
      'reasons': [
        {'reason': 'wrong_item', 'units': 2},
        {'reason': 'damaged', 'units': 1},
      ],
    },
    {
      'product_id': 'mug',
      'name': 'Mug',
      'units_sold': 0,
      'units_returned': 1,
      'return_rate_bps': 0,
      'reasons': [
        {'reason': 'other', 'units': 1},
      ],
    },
  ],
});

Future<void> _pump(
  WidgetTester tester,
  SellerAnalyticsModel analytics, {
  String language = 'en',
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        sellerAnalyticsProvider.overrideWith((ref) async => analytics),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: SellerAnalyticsTab()),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

void main() {
  test('analytics read return rates and reasons, and tolerate older APIs without them', () {
    expect(_analytics.unitsReturned, 4);
    expect(_analytics.returnProducts.first.returnRateBps, 750);
    expect(_analytics.returnProducts.first.reasons.map((reason) => reason.reason), [
      'wrong_item',
      'damaged',
    ]);
    final older = SellerAnalyticsModel.fromJson({});
    expect(older.unitsReturned, 0);
    expect(older.returnProducts, isEmpty);
    expect(older.cancelReasons, isEmpty);
  });

  testWidgets('the seller sees why orders were cancelled', (tester) async {
    await _pump(
      tester,
      .fromJson({
        'cancel_reasons': [
          {'reason': 'found_cheaper', 'orders': 3},
          {'reason': 'not_given', 'orders': 1},
        ],
      }),
    );
    await tester.scrollUntilVisible(
      find.text('No reason given'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Found it cheaper'), findsOneWidget);
    expect(find.text('3 orders'), findsOneWidget);
  });

  testWidgets('the seller sees each product\'s return rate and why items came back', (
    tester,
  ) async {
    await _pump(tester, _analytics);

    expect(find.text('Units returned'), findsOneWidget);
    final lamp = find.byKey(AppWidgetKeys.sellerReturnProduct('lamp'));
    await tester.scrollUntilVisible(lamp, 200, scrollable: find.byType(Scrollable).first);
    expect(
      find.descendant(
        of: lamp,
        matching: find.text('3 of 40 returned · 7.5%\nWrong item: 2\nArrived damaged: 1'),
      ),
      findsOneWidget,
    );
    // Nothing sold in the period to compare with: no rate, only the count.
    expect(
      find.descendant(
        of: find.byKey(AppWidgetKeys.sellerReturnProduct('mug')),
        matching: find.text('1 returned\nSomething else: 1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a period without returns says so', (tester) async {
    await _pump(tester, .fromJson({}));
    final empty = find.text('No returns from orders in this period.');
    await tester.scrollUntilVisible(empty, 200, scrollable: find.byType(Scrollable).first);
    expect(empty, findsOneWidget);
  });

  testWidgets('the Thai returns section fits a phone at 200% text', (tester) async {
    await _pump(tester, _analytics, language: 'th', textScale: 2);
    final mug = find.byKey(AppWidgetKeys.sellerReturnProduct('mug'));
    await tester.scrollUntilVisible(mug, 200, scrollable: find.byType(Scrollable).first);
    expect(mug, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
