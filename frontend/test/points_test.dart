import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';
import 'package:ecommerce_frontend/features/points/domain/repositories/points_repository.dart';
import 'package:ecommerce_frontend/features/points/presentation/providers/points_provider.dart';
import 'package:ecommerce_frontend/features/points/presentation/screens/points_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

class _FakePoints implements PointsRepository {
  @override
  Future<PointsWallet> mine() async => .fromJson(const {
    'balance': 30,
    'owed': 4,
    'expiring_points': 12,
    'expiring_at': '2027-12-25T05:00:00Z',
    'entries': [
      {'id': 'c', 'kind': 'taken_back', 'points': -4, 'created_at': '2027-01-01T05:00:00Z'},
      {'id': 'b', 'kind': 'spent', 'points': -10, 'created_at': '2026-12-30T05:00:00Z'},
      {'id': 'a', 'kind': 'earned', 'points': 44, 'created_at': '2026-12-25T05:00:00Z'},
    ],
  });
}

Future<void> _pump(WidgetTester tester, Widget home, {String language = 'en'}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        pointsRepositoryProvider.overrideWithValue(_FakePoints()),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

void main() {
  test('points pay at most half of the products, and no more than there are', () {
    const wallet = PointsWallet(balance: 30);
    expect(wallet.usableFor(12334), 30);
    expect(wallet.usableFor(5999), 29);
    expect(wallet.usableFor(199), 0);
    expect(wallet.usableFor(-100), 0);
  });

  testWidgets('the points page shows the balance and every change', (tester) async {
    await _pump(tester, const PointsScreen());
    expect(find.text('30 points'), findsOneWidget);
    expect(find.text('12 points expire on Dec 25, 2027'), findsOneWidget);
    expect(find.textContaining('4 points were already spent'), findsOneWidget);
    expect(find.text('+44'), findsOneWidget);
    expect(find.text('-10'), findsOneWidget);
    expect(find.text('Taken back after a refund'), findsOneWidget);
  });

  testWidgets('it fits in Thai at 200%', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, const PointsScreen(), language: 'th');
    expect(find.text('30 คะแนน'), findsOneWidget);
  });

  testWidgets('the checkout names the points it spends', (tester) async {
    await _pump(
      tester,
      const Scaffold(
        body: CheckoutSummary(
          subtotal: 100,
          sellerDiscount: 0,
          platformDiscount: 0,
          points: 30,
          shipping: 0,
          total: 70,
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(AppWidgetKeys.checkoutPointsRow),
        matching: find.textContaining('30.00'),
      ),
      findsOneWidget,
    );
  });
}
