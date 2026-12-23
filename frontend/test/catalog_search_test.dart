import 'dart:io';

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/catalog_sort.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  // Product images go through the network image cache, which asks
  // path_provider for a directory; widget tests have no plugin for it.
  setUp(() {
    final cache = Directory.systemTemp.createTempSync('catalog-search-cache');
    addTearDown(() => cache.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cache.path,
    );
  });

  test('the product page reads the corrected search', () {
    final corrected = ProductPageModel.fromJson({
      'items': <Object?>[],
      'meta': <String, Object?>{},
      'corrected_query': 'lamp',
    });
    expect(corrected.correctedQuery, 'lamp');
    expect(
      ProductPageModel.fromJson({'items': <Object?>[], 'corrected_query': ''}).correctedQuery,
      isNull,
    );
  });

  test('the catalog ranks by relevance unless the shopper picks another sort', () {
    final container = ProviderContainer.test();
    expect(container.read(productSortProvider), CatalogSort.relevance);
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    required String search,
    required ProductPageModel page,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer.test(
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        cartProvider.overrideWith(CartStub.new),
        productsProvider.overrideWith((ref) async => page),
        recentlyViewedProvider.overrideWith((ref) async => const <ProductModel>[]),
      ],
    );
    addTearDown(container.dispose);
    // searchProvider disposes itself without listeners; keep it alive so the
    // search set here is still there when the screen reads it.
    container
      ..listen(searchProvider, (_, _) {})
      ..read(searchProvider.notifier).set(search);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();
  }

  testWidgets('results for a corrected search say so', (tester) async {
    await pumpHome(
      tester,
      search: 'lmap',
      page: const ProductPageModel(items: [product], meta: .empty, correctedQuery: 'lamp'),
    );
    expect(find.byKey(AppWidgetKeys.searchCorrectionNote), findsOneWidget);
    expect(find.text('No results as typed. Showing results for "lamp".'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('a search with no results explains it instead of "no products yet"', (tester) async {
    await pumpHome(
      tester,
      search: 'xyzzyq',
      page: const ProductPageModel(items: [], meta: .empty),
    );
    // The message sits below the search field, categories and toolbar.
    await tester.scrollUntilVisible(
      find.text('No matching products'),
      200,
      scrollable: find
          .descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('No matching products'), findsOneWidget);
    expect(find.textContaining('Nothing matches "xyzzyq"'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.searchCorrectionNote), findsNothing);
  });
}
