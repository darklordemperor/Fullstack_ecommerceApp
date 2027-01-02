import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/order_timeline_card.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_seller_card.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_profile_editor_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_days_off.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

const _days = {'estimated_delivery_from': '2027-01-30', 'estimated_delivery_until': '2027-02-02'};

void main() {
  for (final (status, shown) in [('paid', true), ('shipped', true), ('delivered', false)]) {
    testWidgets('a $status order ${shown ? 'says' : 'no longer says'} when it arrives', (
      tester,
    ) async {
      final order = OrderModel.fromJson({
        'id': 'o1',
        'status': status,
        'items': <Object>[],
        ..._days,
      });
      await _pump(
        tester,
        const SingleChildScrollView(child: OrderTimelineCard(orderId: 'o1')),
        overrides: [customerOrderProvider('o1').overrideWithBuild((_, _) async => order)],
      );
      expect(find.text('Arrives Jan 30 – Feb 2'), shown ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('a product says when it arrives, in Thai too', (tester) async {
    await _pump(
      tester,
      const SingleChildScrollView(
        child: ProductSellerCard(productId: 'p1', sellerKey: 's1'),
      ),
      locale: const Locale('th'),
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        productSellerSummaryProvider('s1').overrideWith(_DatedShop.new),
      ],
    );
    expect(find.text('ได้รับประมาณ 30 ม.ค. – 2 ก.พ.'), findsOneWidget);
  });

  testWidgets('a shop sets its delivery times, and a mixed-up range is refused', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final seller = _Seller();
    await _pump(
      tester,
      const SellerProfileEditorScreen(),
      overrides: [sellerRepositoryProvider.overrideWithValue(seller)],
    );
    final save = find.text('Save storefront');

    await tester.enterText(find.byKey(AppWidgetKeys.sellerDeliveryMinField), '5');
    await tester.enterText(find.byKey(AppWidgetKeys.sellerDeliveryMaxField), '3');
    await tester.tap(save);
    await tester.pumpUntilSettled();
    expect(find.text('The longest delivery cannot be below the shortest.'), findsOneWidget);
    expect(seller.saved, isNull);

    await tester.enterText(find.byKey(AppWidgetKeys.sellerPackingDaysField), '1');
    await tester.enterText(find.byKey(AppWidgetKeys.sellerDeliveryMaxField), '7');
    await tester.tap(save);
    await tester.pumpUntilSettled();
    expect(seller.saved, containsPair('packing_days', 1));
    expect(seller.saved, containsPair('delivery_min_days', 5));
    expect(seller.saved, containsPair('delivery_max_days', 7));
  });

  testWidgets('a save that fails keeps what was typed and says why', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final seller = _Seller()..refuses = true;
    await _pump(
      tester,
      const SellerProfileEditorScreen(),
      overrides: [sellerRepositoryProvider.overrideWithValue(seller)],
    );
    await tester.enterText(find.byKey(AppWidgetKeys.sellerPackingDaysField), '4');
    await tester.enterText(find.byKey(AppWidgetKeys.sellerDeliveryMinField), '5');
    await tester.enterText(find.byKey(AppWidgetKeys.sellerDeliveryMaxField), '7');
    await tester.tap(find.text('Save storefront'));
    await tester.pumpUntilSettled();
    expect(find.byType(AppErrorState), findsNothing);
    expect(find.text('4'), findsOneWidget);

    seller.refuses = false;
    await tester.tap(find.text('Save storefront'));
    await tester.pumpUntilSettled();
    expect(seller.saved, containsPair('packing_days', 4));
  });

  testWidgets('a shop chooses its days off', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final seller = _Seller();
    await _pump(
      tester,
      const SellerProfileEditorScreen(),
      overrides: [sellerRepositoryProvider.overrideWithValue(seller)],
    );
    for (final day in [DateTime.sunday, DateTime.saturday, DateTime.monday, DateTime.monday]) {
      await tester.tap(find.byKey(AppWidgetKeys.shopDayOff(day)));
      await tester.pump();
    }
    await tester.tap(find.byKey(AppWidgetKeys.shopDayOffAdd));
    await tester.pumpUntilSettled();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('1'));
    await tester.tap(find.text('OK'));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Save storefront'));
    await tester.pumpUntilSettled();
    expect(seller.saved, containsPair('closed_weekdays', [6, 7]));
    expect(seller.saved?['closed_dates'], [endsWith('-01')]);

    await tester.tap(find.byTooltip('Remove this date'));
    await tester.pump();
    await tester.tap(find.text('Save storefront'));
    await tester.pumpUntilSettled();
    expect(seller.saved, containsPair('closed_dates', isEmpty));
  });

  test('a shop always keeps a working day', () {
    ShopDaysOffModel days = const ShopDaysOffModel();
    for (int day = DateTime.monday; day <= DateTime.sunday; day++) {
      days = days.toggled(day);
    }
    expect(days.weekdays, [1, 2, 3, 4, 5, 6]);
  });

  testWidgets('customers read the days off in Thai', (tester) async {
    await _pump(
      tester,
      const ShopDaysOffLine(
        daysOff: ShopDaysOffModel(weekdays: [6, 7], dates: ['2027-04-13']),
      ),
      locale: const Locale('th'),
      overrides: const [],
    );
    expect(find.textContaining('วันเสาร์, วันอาทิตย์, 13 เมษายน'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required List<Override> overrides,
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _DatedShop extends ProductSellerSummary {
  @override
  Future<SellerSummaryData> build(String sellerKey) async =>
      SellerSummaryData(profile: .fromJson({'seller_id': 's1', 'shop_name': 'Shop', ..._days}));
}

class _Seller extends Fake implements SellerRepository {
  Map<String, dynamic>? saved;
  bool refuses = false;

  @override
  Future<SellerProfileModel> profile() async => .fromJson({'seller_id': 's1'});

  @override
  Future<SellerProfileModel> updateProfile(SellerProfileDraft draft) async {
    if (refuses) throw Exception('no answer');
    saved = draft.toJson();
    return .fromJson({'seller_id': 's1', ...draft.toJson()});
  }
}
