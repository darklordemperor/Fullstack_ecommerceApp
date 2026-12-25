import 'package:ecommerce_frontend/features/product/domain/entities/product_category.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_category_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Categories implements ProductCategoryRepository {
  List<ProductCategory>? stored;

  @override
  Future<List<ProductCategory>> list() async => stored ?? (throw StateError('no answer'));
}

const _clothing = ProductCategory(code: 'Fashion', nameEn: 'Clothing', nameTh: 'เสื้อผ้า');

ProviderContainer _container(_Categories categories) =>
    .test(overrides: [productCategoryRepositoryProvider.overrideWithValue(categories)]);

void main() {
  test('the initial categories stay until the shop answers', () async {
    final categories = _Categories();
    final container = _container(categories);
    final shown = <List<ProductCategory>>[];
    container.listen(
      productCategoriesProvider,
      (_, next) => shown.add(next),
      fireImmediately: true,
    );
    await pumpEventQueue();
    expect(shown, [ProductCategory.initial]);

    categories.stored = [_clothing];
    container.invalidate(loadedCategoriesProvider);
    await pumpEventQueue();
    // A later failure keeps the last loaded list.
    categories.stored = null;
    container.invalidate(loadedCategoriesProvider);
    await pumpEventQueue();
    expect(shown, [
      ProductCategory.initial,
      [_clothing],
    ]);
  });

  test('typed text finds a category by its name in either language', () {
    expect(_clothing.matches('cloth'), isTrue);
    expect(_clothing.matches('เสื้อ'), isTrue);
    expect(_clothing.matches('fashion'), isFalse);
  });

  testWidgets('a product card shows the name and leaves room for the discount', (tester) async {
    final long = ProductCategory(code: 'Fashion', nameEn: 'Clothing ' * 4, nameTh: 'เสื้อผ้า');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: _container(_Categories()..stored = [long]),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: SizedBox(
              width: 170,
              height: 320,
              child: ProductCard(
                productId: 'p1',
                name: 'Shirt',
                image: '',
                category: 'Fashion',
                price: 100,
                salePrice: 80,
                saleDiscountPercent: 20,
                sellerName: 'Shop',
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Fashion'), findsNothing);
    final badge = tester.getRect(find.byType(ProductCategoryBadge));
    final discount = tester.getRect(find.byType(FlashSaleDiscountBadge));
    expect(badge.right, lessThanOrEqualTo(discount.left));
    expect(tester.takeException(), isNull);
  });

  testWidgets('labels use the current name, and the code when unknown', (tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: _container(_Categories()..stored = [_clothing]),
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Column(
              children: [
                for (final code in ['Fashion', 'Garden']) Text(ref.categoryLabel(context, code)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Clothing'), findsOneWidget);
    expect(find.text('Garden'), findsOneWidget);
  });
}
