import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_category.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/change_products_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';
import 'helpers/settle.dart';

typedef _Change = ({List<String> ids, bool? hidden, String? category});

void main() {
  Future<List<_Change>> open(
    WidgetTester tester, {
    bool fails = false,
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    final changes = <_Change>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productCategoriesProvider.overrideWithValue(ProductCategory.initial),
          sellerProductMutationProvider.overrideWith(() => _FakeMutation(changes, fails: fails)),
          sellerProductsProvider.overrideWith(
            () => FixedSellerProducts([
              for (final id in ['a', 'b', 'c'])
                ProductModel.fromJson({
                  'id': id,
                  'name': 'Lamp $id',
                  'category': 'Home',
                  'hidden': id == 'c',
                }),
            ]),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: const ChangeProductsScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    return changes;
  }

  bool enabled(WidgetTester tester, Key key) =>
      tester.widget<FilledButton>(find.byKey(key)).onPressed != null;

  testWidgets('ticked products are hidden together', (tester) async {
    final changes = await open(tester);
    expect(enabled(tester, AppWidgetKeys.changeProductsHide), isFalse);
    await tester.tap(find.byKey(AppWidgetKeys.changeProduct('a')));
    await tester.tap(find.byKey(AppWidgetKeys.changeProduct('b')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.changeProductsHide));
    await tester.pumpUntilSettled();
    expect(changes.single.ids, ['a', 'b']);
    expect(changes.single.hidden, isTrue);
    expect(changes.single.category, isNull);
    expect(find.text('2 products changed.'), findsOneWidget);
    expect(enabled(tester, AppWidgetKeys.changeProductsHide), isFalse);
  });

  testWidgets('all of them move to a category', (tester) async {
    final changes = await open(tester);
    await tester.tap(find.byKey(AppWidgetKeys.changeProductsAll));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.changeProductsCategory));
    await tester.pumpUntilSettled();
    await tester.tap(find.widgetWithText(SimpleDialogOption, 'Food'));
    await tester.pumpUntilSettled();
    expect(changes.single.ids, ['a', 'b', 'c']);
    expect(changes.single.hidden, isNull);
    expect(changes.single.category, 'Food');
  });

  testWidgets('a change that fails keeps the ticks', (tester) async {
    await open(tester, fails: true);
    await tester.tap(find.byKey(AppWidgetKeys.changeProduct('c')));
    await tester.pumpUntilSettled();
    await tester.tap(find.byKey(AppWidgetKeys.changeProductsShow));
    await tester.pumpUntilSettled();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(enabled(tester, AppWidgetKeys.changeProductsShow), isTrue);
  });

  testWidgets('it fits a small phone in Thai at 200% text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await open(tester, locale: const Locale('th'), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.byKey(AppWidgetKeys.changeProductsAll), findsOneWidget);
  });
}

class _FakeMutation extends SellerProductMutation {
  _FakeMutation(this.changes, {required this.fails});

  final List<_Change> changes;
  final bool fails;

  @override
  SellerProductMutationState build() => const SellerProductMutationState();

  @override
  Future<int?> changeMany(List<String> productIds, {bool? hidden, String? category}) async {
    changes.add((ids: productIds, hidden: hidden, category: category));
    return fails ? null : productIds.length;
  }
}
