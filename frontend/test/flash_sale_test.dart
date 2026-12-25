import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/repositories/flash_sale_repository.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/providers/flash_sale_provider.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/flash_sale_widgets.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/seller_flash_sales_tab.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/flash_sale_offer.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_category.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  group('flash sale pricing', () {
    test('takes the percentage off like the server, rounding half up', () {
      final offer = _offer(discountPercent: 15);
      expect(offer.priceFor(9.99), 8.49); // 849.15 satang
      expect(_offer(discountPercent: 25).priceFor(19.99), 14.99); // 1499.25
      expect(_offer(discountPercent: 50).priceFor(1.50), 0.75);
      expect(_offer(discountPercent: 20).priceFor(1000), 800);
    });

    test('products price variants through their sale', () {
      final product = ProductModel.fromJson({
        'id': 'p1',
        'price_satang': 50000,
        'variants': [
          {'id': 'm', 'name': 'M', 'price_satang': 60000, 'stock': 3},
        ],
        'flash_sale': {
          'id': 's1',
          'discount_percent': 25,
          'sale_price_satang': 37500,
          'remaining_units': 4,
          'quantity_limit': 10,
          'per_customer_limit': 2,
          'ends_at': '2026-12-07T10:00:00Z',
        },
      });
      expect(product.flashSale?.salePrice, 375);
      expect(product.flashSale?.soldShare, closeTo(0.6, 1e-9));
      expect(product.priceNow(), 375);
      expect(product.priceNow(product.variants.single), 450);
      expect(ProductModel.fromJson({'id': 'p2', 'price_satang': 100}).flashSale, isNull);
    });

    test('cart lines keep the regular price only when a sale prices them', () {
      final sale = CartItemModel.fromJson({
        'product_id': 'p1',
        'price_satang': 80000,
        'flash_sale_id': 's1',
        'regular_price_satang': 100000,
        'quantity': 2,
      });
      expect(sale.price, 800);
      expect(sale.regularPrice, 1000);
      expect(sale.copyWith(quantity: 1).regularPrice, 1000);
      expect(
        CartItemModel.fromJson({'product_id': 'p1', 'price_satang': 100}).regularPrice,
        isNull,
      );
    });

    test('a draft sends the window in UTC', () {
      final start = DateTime.utc(2026, 12, 6, 12);
      final json = FlashSaleDraft(
        productId: 'p1',
        discountPercent: 20,
        quantityLimit: 10,
        perCustomerLimit: 2,
        startsAt: start,
        duration: const Duration(hours: 6),
      ).toJson();
      expect(json['starts_at'], '2026-12-06T12:00:00.000Z');
      expect(json['ends_at'], '2026-12-06T18:00:00.000Z');
    });
  });

  testWidgets('a product card on sale shows the discount and both prices', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [productCategoriesProvider.overrideWithValue(ProductCategory.initial)],
        child: _app(
          SizedBox(
            width: 180,
            height: 340,
            child: ProductCard(
              productId: 'p1',
              name: 'Kettle',
              image: '',
              category: 'Home',
              price: 1000,
              salePrice: 800,
              saleDiscountPercent: 20,
              sellerName: 'Shop',
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('-20%'), findsOneWidget);
    expect(find.text('฿800.00'), findsOneWidget);
    final regular = tester.widget<Text>(find.textContaining('1,000'));
    expect(regular.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('the product banner counts down to the end', (tester) async {
    await tester.pumpWidget(
      _app(
        FlashSaleBanner(
          discountPercent: 30,
          endsAt: .now().add(const Duration(hours: 1, minutes: 2, seconds: 3)),
          remainingUnits: 4,
          soldShare: 0.6,
          perCustomerLimit: 2,
        ),
      ),
    );
    expect(find.textContaining('Ends in 1:02:0'), findsOneWidget);
    expect(find.text('4 left at this price'), findsOneWidget);
    expect(find.text('Limit 2 per customer'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Ends in 1:02:0'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sale UI fits in Thai at 200% text on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [productCategoriesProvider.overrideWithValue(ProductCategory.initial)],
        child: MaterialApp(
          locale: const Locale('th'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const .linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  FlashSaleBanner(
                    discountPercent: 30,
                    endsAt: .now().add(const Duration(days: 2, hours: 3)),
                    remainingUnits: 1234,
                    soldShare: 0.2,
                    perCustomerLimit: 10,
                  ),
                  SizedBox(
                    width: 168,
                    height: 340 + 120,
                    child: ProductCard(
                      productId: 'p1',
                      name: 'หูฟังตัดเสียงรบกวนไร้สายรุ่นใหม่ล่าสุด',
                      image: '',
                      category: 'อิเล็กทรอนิกส์',
                      price: 32900,
                      salePrice: 26320,
                      saleDiscountPercent: 20,
                      sellerName: 'ร้านเดโม่',
                      onTap: () {},
                    ),
                  ),
                  SellerFlashSaleCard(
                    id: 's1',
                    productName: 'รองเท้าวิ่งน้ำหนักเบาพิเศษสำหรับมาราธอน',
                    status: 'sold_out',
                    discountPercent: 20,
                    soldUnits: 30,
                    quantityLimit: 30,
                    perCustomerLimit: 2,
                    startsAt: .utc(2026, 12, 6, 10),
                    endsAt: .utc(2026, 12, 13, 10),
                    onCancel: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('ขายหมดแล้ว'), findsOneWidget);
    expect(
      find.textContaining('สิ้นสุดใน 2 วัน 2:59:'),
      findsOneWidget,
      reason: 'days lead long countdowns',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the seller schedules and cancels flash sales', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FlashSaleRepositoryFake();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => SettingsStub('en')),
          flashSaleRepositoryProvider.overrideWithValue(repository),
          sellerProductsProvider.overrideWith(() => FixedSellerProducts([product])),
        ],
        child: _app(const SellerFlashSalesTab(), scoped: false),
      ),
    );
    await tester.pumpUntilSettled();
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('-20% · 3 of 10 sold · Limit 2 per customer'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.sellerCancelFlashSale('s1')));
    await tester.pumpUntilSettled();
    expect(repository.cancelled, ['s1']);
    expect(find.text('Flash sale cancelled.'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.sellerNewFlashSaleButton));
    await tester.pumpUntilSettled();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpUntilSettled();
    await tester.tap(find.text(product.name).last);
    await tester.pumpUntilSettled();
    await tester.enterText(find.widgetWithText(TextFormField, 'Discount (%)'), '95');
    await tester.tap(find.byKey(AppWidgetKeys.flashSaleSaveButton));
    await tester.pumpUntilSettled();
    expect(find.text('Enter 5–90'), findsOneWidget, reason: 'out-of-range discounts stay local');
    expect(repository.created, isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'Discount (%)'), '30');
    await tester.tap(find.byKey(AppWidgetKeys.flashSaleSaveButton));
    await tester.pumpUntilSettled();
    final draft = repository.created.single;
    expect(
      (draft.productId, draft.discountPercent, draft.quantityLimit, draft.perCustomerLimit),
      (product.id, 30, 10, 2),
    );
    expect(draft.duration, const Duration(days: 1));
    expect(find.text('Flash sale saved.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
}

FlashSaleOffer _offer({required int discountPercent}) => FlashSaleOffer(
  id: 's',
  discountPercent: discountPercent,
  salePrice: 0,
  remainingUnits: 1,
  quantityLimit: 1,
  perCustomerLimit: 1,
  endsAt: .utc(2026),
);

Widget _app(Widget child, {bool scoped = true}) {
  final app = MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
  return scoped ? ProviderScope(child: app) : app;
}

class _FlashSaleRepositoryFake implements FlashSaleRepository {
  final created = <FlashSaleDraft>[];
  final cancelled = <String>[];

  FlashSaleModel _sale(String status) => FlashSaleModel(
    id: 's1',
    productId: product.id,
    productName: product.name,
    discountPercent: 20,
    quantityLimit: 10,
    remainingUnits: 7,
    perCustomerLimit: 2,
    startsAt: .utc(2026, 12, 6, 10),
    endsAt: .utc(2026, 12, 7, 10),
    status: status,
  );

  @override
  Future<List<ProductModel>> activeProducts({int limit = 20}) async => const [];

  @override
  Future<PagedList<FlashSaleModel>> sellerSales({int page = 1}) async =>
      PagedList([_sale(cancelled.isEmpty ? 'active' : 'cancelled')]);

  @override
  Future<FlashSaleModel> create(FlashSaleDraft draft) async {
    created.add(draft);
    return _sale('scheduled');
  }

  @override
  Future<FlashSaleModel> cancel(String saleId) async {
    cancelled.add(saleId);
    return _sale('cancelled');
  }
}
