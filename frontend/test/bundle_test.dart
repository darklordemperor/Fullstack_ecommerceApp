import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/bundle/domain/entities/bundle_models.dart';
import 'package:ecommerce_frontend/features/bundle/domain/repositories/bundle_repository.dart';
import 'package:ecommerce_frontend/features/bundle/presentation/providers/bundle_provider.dart';
import 'package:ecommerce_frontend/features/bundle/presentation/screens/seller_bundles_screen.dart';
import 'package:ecommerce_frontend/features/bundle/presentation/widgets/bundle_offers_section.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

final _products = [
  for (final (id, name) in [('lamp', 'Lamp'), ('bulb', 'Bulb')])
    ProductModel.fromJson({'id': id, 'name': name, 'price': 100, 'stock': 3, 'category': 'Home'}),
];

class _FakeBundles implements BundleRepository {
  _FakeBundles({this.hasOptions = false});

  final bool hasOptions;
  final created = <SellerBundleModel>[];
  final removed = <String>[];

  @override
  Future<List<BundleOfferModel>> ofProduct(String productId) async => [
    BundleOfferModel(
      id: 'set',
      name: 'ชุดโคมไฟพร้อมหลอดไฟสำหรับห้องนอน',
      discountPercent: 10,
      products: _products,
      regularSatang: 20000,
      priceSatang: 18000,
      hasOptions: hasOptions,
    ),
  ];

  @override
  Future<List<SellerBundleModel>> mine() async => const [];

  @override
  Future<SellerBundleModel> create({
    required String name,
    required List<String> productIds,
    required int discountPercent,
  }) async {
    final bundle = SellerBundleModel(
      id: 'new',
      name: name,
      discountPercent: discountPercent,
      productIds: productIds,
      products: _products,
    );
    created.add(bundle);
    return bundle;
  }

  @override
  Future<void> remove(String id) async => removed.add(id);
}

class _FakeCart extends Cart {
  _FakeCart(this.onAdd);

  final void Function(String line) onAdd;

  @override
  Future<CartModel> build() async => .empty();

  @override
  Future<void> add(String productId, int quantity, {String? variantId}) async =>
      onAdd('$productId x$quantity');
}

Future<void> _pump(
  WidgetTester tester,
  BundleRepository repository,
  Widget home, {
  String language = 'en',
  void Function(String line)? onAdd,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        bundleRepositoryProvider.overrideWithValue(repository),
        cartProvider.overrideWith(() => _FakeCart(onAdd ?? (_) {})),
        sellerProductsProvider.overrideWith(() => FixedSellerProducts(_products)),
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

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpUntilSettled();
}

const _offers = Scaffold(
  body: SingleChildScrollView(child: BundleOffersSection(productId: 'lamp')),
);

void main() {
  testWidgets('a shop creates and removes a bundle', (tester) async {
    final repository = _FakeBundles();
    await _pump(tester, repository, const SellerBundlesScreen());

    await _tap(tester, find.byKey(AppWidgetKeys.bundleCreate));
    await tester.enterText(find.byKey(AppWidgetKeys.bundleName), ' Light set ');
    await tester.enterText(find.byKey(AppWidgetKeys.bundlePercent), '15');
    await _tap(tester, find.byKey(AppWidgetKeys.bundleSave));
    expect(find.textContaining('choose 2 to 5 products'), findsOneWidget);
    expect(repository.created, isEmpty);

    await _tap(tester, find.byKey(AppWidgetKeys.bundleProducts));
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionProduct('lamp')));
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionProduct('bulb')));
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionProductsSave));
    await _tap(tester, find.byKey(AppWidgetKeys.bundleSave));
    expect(repository.created.single.name, 'Light set');
    expect(repository.created.single.productIds, ['lamp', 'bulb']);
    expect(find.text('Light set (-15%)'), findsOneWidget);
    expect(find.text('Lamp + Bulb'), findsOneWidget);

    await _tap(tester, find.byTooltip('Remove bundle'));
    await _tap(tester, find.text('Remove'));
    expect(repository.removed, ['new']);
    expect(find.text('Light set (-15%)'), findsNothing);
  });

  testWidgets('a shopper adds the whole bundle, also in Thai at 200%', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final added = <String>[];
    await _pump(tester, _FakeBundles(), _offers, language: 'th', onAdd: added.add);
    expect(find.textContaining('(-10%)'), findsOneWidget);
    await _tap(tester, find.byKey(AppWidgetKeys.bundleAddAll('set')));
    expect(added, ['lamp x1', 'bulb x1']);
  });

  testWidgets('products with options are added from their own pages', (tester) async {
    await _pump(tester, _FakeBundles(hasOptions: true), _offers);
    expect(find.textContaining('From '), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.bundleAddAll('set')), findsNothing);
  });

  testWidgets('the checkout shows what bundles take off', (tester) async {
    await _pump(
      tester,
      _FakeBundles(),
      const Scaffold(
        body: CheckoutSummary(
          subtotal: 200,
          bundleDiscount: 20,
          sellerDiscount: 0,
          platformDiscount: 0,
          shipping: 0,
          total: 180,
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(AppWidgetKeys.checkoutBundleRow),
        matching: find.textContaining('20.00'),
      ),
      findsOneWidget,
    );
  });
}
