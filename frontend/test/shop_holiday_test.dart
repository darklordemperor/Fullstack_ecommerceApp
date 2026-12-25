import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_purchase_bar.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_profile_editor_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_section.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('a seller closes the shop with a message and opens it again', (tester) async {
    final seller = _Seller();
    await _pump(
      tester,
      Consumer(
        builder: (_, ref, _) => switch (ref.watch(sellerProfileEditorProvider).value) {
          final profile? => ShopHolidaySection(profile: profile),
          null => const SizedBox.shrink(),
        },
      ),
      overrides: [sellerRepositoryProvider.overrideWithValue(seller)],
    );

    await tester.tap(find.byKey(AppWidgetKeys.shopHolidayStart));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('OK'));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.shopHolidayMessage), ' Gone fishing ');
    await tester.tap(find.byKey(AppWidgetKeys.shopHolidayConfirm));
    await tester.pumpUntilSettled();
    expect(seller.until!.isAfter(.now()), isTrue);
    expect(find.text('Gone fishing'), findsOneWidget);
    expect(find.textContaining('takes orders again on'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.shopHolidayEnd));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.shopHolidayStart), findsOneWidget);
  });

  testWidgets('a closed shop\'s product can go in the cart but not be bought', (tester) async {
    await _pump(
      tester,
      ProductPurchaseBar(
        sellerId: 's1',
        enabled: true,
        needsSelection: false,
        onAdd: () {},
        onBuy: () {},
      ),
      overrides: [productSellerSummaryProvider('s1').overrideWith(_ClosedShop.new)],
    );
    expect(find.text('Gone fishing'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNotNull);
  });

  testWidgets('nothing can be bought without a connection', (tester) async {
    await _pump(
      tester,
      ProductPurchaseBar(
        sellerId: 's1',
        enabled: true,
        needsSelection: false,
        onAdd: () {},
        onBuy: () {},
      ),
      overrides: [
        productSellerSummaryProvider('s1').overrideWith(_ClosedShop.new),
        offlineProvider.overrideWithBuild((_, _) => true),
      ],
    );
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
  });
}

Future<void> _pump(WidgetTester tester, Widget child, {required List<Override> overrides}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

SellerProfileModel _profile({String? until, String message = ''}) =>
    .fromJson({'seller_id': 's1', 'holiday_until': until, 'holiday_message': message});

class _ClosedShop extends ProductSellerSummary {
  @override
  Future<SellerSummaryData> build(String sellerKey) async => SellerSummaryData(
    profile: _profile(until: '2999-01-05', message: 'Gone fishing'),
  );
}

class _Seller extends Fake implements SellerRepository {
  DateTime? until;

  @override
  Future<SellerProfileModel> profile() async => _profile();

  @override
  Future<SellerProfileModel> startHoliday(DateTime until, String message) async {
    this.until = until;
    return _profile(until: until.toIso8601String().substring(0, 10), message: message);
  }

  @override
  Future<SellerProfileModel> endHoliday() async => _profile();
}
