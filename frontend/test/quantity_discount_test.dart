import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/quantity_discount_button.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

ProductModel _product({bool onSale = false, bool discounted = true}) => .fromJson({
  'id': 'mug',
  'name': 'Mug',
  'price_satang': 9999,
  'stock': 9,
  'variants': [
    {'id': 'l', 'name': 'Large', 'price_satang': 3333, 'stock': 9, 'active': true},
  ],
  if (discounted) 'quantity_discount': {'min_quantity': 3, 'discount_percent': 15},
  if (onSale)
    'flash_sale': {
      'id': 'sale',
      'discount_percent': 5,
      'ends_at': '2030-01-01T00:00:00Z',
      'remaining_units': 5,
      'quantity_limit': 5,
    },
});

void main() {
  test('the price is the one the server charges', () {
    final product = _product();
    expect(product.priceNow(null, 2), 99.99);
    expect(product.priceNow(null, 3), 84.99);
    expect(product.priceNow(product.variants.single, 3), 28.33);
    expect(_product(onSale: true).priceNow(null, 3), 94.99, reason: 'a flash sale replaces it');
  });

  test('a cart line names its discount', () {
    final line = CartItemModel.fromJson(const {
      'price_satang': 8499,
      'regular_price_satang': 9999,
      'quantity_discount_percent': 15,
    });
    expect((line.regularPrice, line.quantityDiscountPercent), (99.99, 15));
  });

  testWidgets('a seller sets the discount and is told what does not fit', (tester) async {
    final changes = await _pump(tester, _product(discounted: false));
    await tester.tap(find.text('Add quantity discount'));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byKey(AppWidgetKeys.quantityDiscountUnits), '1');
    await tester.enterText(find.byKey(AppWidgetKeys.quantityDiscountPercent), '95');
    await tester.tap(find.byKey(AppWidgetKeys.quantityDiscountSave));
    await tester.pump();
    expect(find.text('Enter 2 to 100'), findsOneWidget);
    expect(find.text('Enter 1 to 90'), findsOneWidget);
    expect(changes, isEmpty);

    await tester.enterText(find.byKey(AppWidgetKeys.quantityDiscountUnits), '4');
    await tester.enterText(find.byKey(AppWidgetKeys.quantityDiscountPercent), '20');
    await tester.tap(find.byKey(AppWidgetKeys.quantityDiscountSave));
    await tester.pumpUntilSettled();
    expect((changes.single?.minQuantity, changes.single?.discountPercent), (4, 20));
  });

  testWidgets('a seller removes the discount, in Thai at 200% text', (tester) async {
    final changes = await _pump(tester, _product(), language: 'th', textScale: 2);
    await tester.tap(find.text('ซื้อ 3 ชิ้น ลด 15%'));
    await tester.pumpUntilSettled();
    await tester.ensureVisible(find.text('นำออก'));
    await tester.pump();
    await tester.tap(find.text('นำออก'));
    await tester.pumpUntilSettled();
    expect(changes, [null]);
  });
}

Future<List<QuantityDiscount?>> _pump(
  WidgetTester tester,
  ProductModel product, {
  String language = 'en',
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = const Size(360, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final changes = <QuantityDiscount?>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub(language)),
        sellerProductMutationProvider.overrideWith(() => _Mutation(changes)),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: QuantityDiscountButton(product: product)),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  return changes;
}

class _Mutation extends SellerProductMutation {
  _Mutation(this.changes);

  final List<QuantityDiscount?> changes;

  @override
  Future<bool> setQuantityDiscount(String productId, QuantityDiscount? discount) async {
    changes.add(discount);
    return true;
  }
}
