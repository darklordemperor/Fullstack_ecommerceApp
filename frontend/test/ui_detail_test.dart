import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_detail_controls.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/restock_alert_control.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/stock_alert_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_dashboard_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';
import 'helpers/product_question_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';
import 'helpers/stock_alert_fakes.dart';

void main() {
  // Product images read the active API address from a provider.
  Widget app(Widget home, {String language = 'en'}) => ProviderScope(
    child: MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: home),
    ),
  );

  test('counts use plural copy in both languages', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final th = lookupAppLocalizations(const Locale('th'));
    expect(en.itemCount(1), '1 item');
    expect(en.itemCount(3), '3 items');
    expect(en.unitsSoldCount(1), '1 unit sold');
    expect(en.unitsSoldCount(4), '4 units sold');
    expect(en.orderCount(2), '2 orders');
    expect(th.itemCount(1), '1 รายการ');
    expect(th.unitsSoldCount(4), 'ขายแล้ว 4 ชิ้น');
  });

  testWidgets('order status badges: gradient while open, outline once closed', (tester) async {
    await tester.pumpWidget(
      app(
        const Column(
          children: [
            AppOrderStatusBadge(status: 'pending_payment'),
            AppOrderStatusBadge(status: 'shipped'),
            AppOrderStatusBadge(status: 'cancelled'),
          ],
        ),
      ),
    );
    final pills = tester.widgetList<AppGradientPill>(find.byType(AppGradientPill)).toList();
    expect(pills, hasLength(2), reason: 'cancelled is not on a gradient');
    expect(pills.first.accent, isFalse, reason: 'awaiting payment uses the brand gradient');
    expect(pills.last.accent, isTrue);
    expect(find.text('Cancelled'), findsOneWidget);
  });

  testWidgets('a line item shows its unit price and quantity on one row', (tester) async {
    await tester.pumpWidget(
      app(
        const AppLineItemTile(
          image: '',
          name: 'Linen shirt',
          meta: 'Demo shop',
          price: '฿890.00',
          quantity: 2,
        ),
      ),
    );
    final price = tester.getCenter(find.text('฿890.00'));
    final quantity = tester.getCenter(find.text('× 2'));
    expect((price.dy - quantity.dy).abs(), lessThan(4));
    expect(quantity.dx, greaterThan(price.dx));
  });

  testWidgets('the count badge hides at zero and caps at 99+', (tester) async {
    await tester.pumpWidget(
      app(const AppCountBadge(count: 0, child: SizedBox.square(dimension: 48))),
    );
    expect(find.byType(CircleAvatar), findsNothing);
    await tester.pumpWidget(
      app(const AppCountBadge(count: 120, child: SizedBox.square(dimension: 48))),
    );
    await tester.pumpUntilSettled();
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('skeletons read as one loading element', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(const AppSkeletonList(rows: 2)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a sold-out product says so instead of offering a quantity', (tester) async {
    const soldOut = ProductModel(
      id: 'sold-out',
      sellerId: 'seller',
      sellerName: 'Shop',
      name: 'Serum',
      description: 'Bright.',
      price: 1190,
      stock: 0,
      category: 'Beauty',
      images: [],
    );
    final container = ProviderContainer.test(
      overrides: [
        authProvider.overrideWith(SignedOutAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        cartProvider.overrideWith(CartStub.new),
        productDetailProvider(soldOut.id).overrideWith((ref) async => soldOut),
        productQuestionRepositoryProvider.overrideWithValue(FakeProductQuestionRepository()),
        stockAlertRepositoryProvider.overrideWithValue(FakeStockAlertRepository()),
        reviewsProvider(soldOut.id).overrideWith(
          (ref) async => const ReviewPageModel(items: [], meta: .empty, average: 0, count: 0),
        ),
        productSellerSummaryProvider(soldOut.sellerId).overrideWith(SellerSummaryStub.new),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductDetailScreen(id: soldOut.id),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.productOutOfStock), findsOneWidget);
    expect(find.byType(ProductQuantityStepper), findsNothing);
    expect(find.text('Out of stock'), findsWidgets, reason: 'badge on the photo and the chip');
    // Zero counters are hidden ("Verified reviews" also contains "views").
    expect(find.textContaining(RegExp(r'^\d+ saved$')), findsNothing);
    expect(find.textContaining(RegExp(r'^\d+ views?$')), findsNothing);
    // Signed out, the sold-out panel still offers the alert (it asks to sign in).
    expect(find.byKey(AppWidgetKeys.productRestockNotifyButton), findsOneWidget);
  });

  Future<ProviderContainer> pumpRestockControl(
    WidgetTester tester, {
    required bool signedIn,
    required RestockGrowthRepository repository,
    required VoidCallback onSignInRequired,
  }) async {
    final container = ProviderContainer.test(
      overrides: [
        authProvider.overrideWith(signedIn ? SignedInAuthStub.new : SignedOutAuthStub.new),
        growthRepositoryProvider.overrideWithValue(repository),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RestockAlertControl(productId: 'serum', onSignInRequired: onSignInRequired),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    return container;
  }

  testWidgets('a guest asking for a restock alert is sent to sign in', (tester) async {
    final repository = RestockGrowthRepository();
    int signInRequests = 0;
    await pumpRestockControl(
      tester,
      signedIn: false,
      repository: repository,
      onSignInRequired: () => signInRequests++,
    );

    await tester.tap(find.byKey(AppWidgetKeys.productRestockNotifyButton));
    await tester.pumpUntilSettled();
    expect(signInRequests, 1);
    expect(repository.waiting, isEmpty);
  });

  testWidgets('a customer starts and stops waiting for a restock', (tester) async {
    final repository = RestockGrowthRepository();
    await pumpRestockControl(
      tester,
      signedIn: true,
      repository: repository,
      onSignInRequired: () => fail('a signed-in customer is not sent to sign in'),
    );
    expect(find.text("Notify me when it's back"), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.productRestockNotifyButton));
    await tester.pumpUntilSettled();
    expect(repository.waiting, {'serum'});
    expect(find.text("We'll notify you when it's back in stock."), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.productRestockNotifyButton), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.productRestockCancelButton));
    await tester.pumpUntilSettled();
    expect(repository.waiting, isEmpty);
    expect(find.byKey(AppWidgetKeys.productRestockNotifyButton), findsOneWidget);
  });

  testWidgets('the add-product button belongs to the Products tab only', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer.test(
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        sellerStatsProvider.overrideWith((ref) async => {}),
        sellerProductsProvider.overrideWith(() => FixedSellerProducts([product])),
        sellerOrdersProvider.overrideWith(() => FixedSellerOrders(const [])),
        sellerAnalyticsProvider.overrideWith((ref) async => SellerAnalyticsModel.fromJson({})),
        sellerCouponsProvider.overrideWith((ref) async => []),
        sellerInventoryMovementsProvider.overrideWith(
          (ref) async => InventoryMovementPage.fromJson({}),
        ),
        sellerRestockWaitingProvider.overrideWith((ref) async => {product.id: 2}),
        productQuestionRepositoryProvider.overrideWithValue(FakeProductQuestionRepository()),
        stockAlertRepositoryProvider.overrideWithValue(FakeStockAlertRepository()),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SellerDashboardScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    AnimatedScale scale() => tester.widget<AnimatedScale>(
      find.ancestor(of: find.byType(FloatingActionButton), matching: find.byType(AnimatedScale)),
    );
    expect(scale().scale, 1);
    expect(
      find.text('2 customers waiting'),
      findsOneWidget,
      reason: 'restock demand on the product',
    );

    await tester.tap(find.descendant(of: find.byType(Tab), matching: find.text('Orders')));
    await tester.pumpUntilSettled();
    expect(scale().scale, 0);
    expect(
      tester.getSemantics(find.byType(FloatingActionButton)),
      isSemantics(hasEnabledState: true, isEnabled: false),
      reason: 'the hidden add button is disabled',
    );
    expect(find.text('Analytics'), findsOneWidget, reason: 'the tab label is localized');
  });
}

/// Growth repository fake holding only the restock alert state.
class RestockGrowthRepository extends Fake implements GrowthRepository {
  final waiting = <String>{};

  @override
  Future<bool> isWaitingForRestock(String productId) async => waiting.contains(productId);

  @override
  Future<void> subscribeRestockAlert(String productId) async => waiting.add(productId);

  @override
  Future<void> unsubscribeRestockAlert(String productId) async => waiting.remove(productId);
}
