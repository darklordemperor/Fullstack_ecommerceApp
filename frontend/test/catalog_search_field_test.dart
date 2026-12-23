import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/search_option.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/recent_search_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/search_suggestion_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/search_suggestion_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/catalog_search_field.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

final _field = find.byKey(AppWidgetKeys.catalogSearchField);

void main() {
  testWidgets('typing asks once after a pause and opens the product', (tester) async {
    final suggestions = _Suggestions();
    await _pump(tester, suggestions, _Recent());
    await tester.enterText(_field, 'la');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(_field, 'lam');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpUntilSettled();
    expect(suggestions.asked, ['lam']);
    expect(find.text('Lamp shop'), findsOneWidget);
    await tester.tap(find.text('Desk Lamp'));
    await tester.pumpUntilSettled();
    expect(find.text('product p1'), findsOneWidget);
  });

  testWidgets('a category is found by its Thai name in the English app', (tester) async {
    final container = await _pump(tester, _Suggestions()..fails = true, _Recent());
    await tester.enterText(_field, 'อาหาร');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Food'));
    await tester.pumpUntilSettled();
    expect(container.read(categoryProvider), 'Food');
    expect(container.read(searchProvider), '');
  });

  testWidgets('recent searches are offered, repeated and cleared', (tester) async {
    final recent = _Recent(['shirt', 'mug']);
    final container = await _pump(tester, _Suggestions(), recent);
    await tester.tap(_field);
    await tester.pumpUntilSettled();
    await tester.tap(find.text('mug'));
    await tester.pumpUntilSettled();
    expect(container.read(searchProvider), 'mug');
    expect(recent.stored, ['mug', 'shirt']);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpUntilSettled();
    expect(container.read(searchProvider), '');
    await tester.tap(_field);
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Clear recent searches'));
    await tester.pumpUntilSettled();
    expect(recent.stored, isEmpty);
  });

  testWidgets('Enter searches the typed text and remembers it', (tester) async {
    final recent = _Recent(['Lamp']);
    final container = await _pump(tester, _Suggestions(), recent);
    await tester.enterText(_field, ' lamp ');
    await tester.testTextInput.receiveAction(.search);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpUntilSettled();
    expect(container.read(searchProvider), 'lamp');
    expect(recent.stored, ['lamp']);
    expect(find.text('product p1'), findsNothing);
  });
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _Suggestions suggestions,
  _Recent recent,
) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            const Scaffold(body: CatalogSearchField(categories: ['Fashion', 'Food'])),
      ),
      GoRoute(
        path: '/products/:id',
        builder: (_, state) => Scaffold(body: Text('product ${state.pathParameters['id'] ?? ''}')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(SignedInAuthStub.new),
        searchSuggestionRepositoryProvider.overrideWithValue(suggestions),
        recentSearchRepositoryProvider.overrideWithValue(recent),
      ],
      child: Consumer(
        builder: (_, ref, child) {
          // The catalog page keeps these alive in the app.
          ref
            ..watch(searchProvider)
            ..watch(categoryProvider)
            ..watch(productPageProvider);
          return child!;
        },
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  return ProviderScope.containerOf(tester.element(find.byType(CatalogSearchField)));
}

class _Suggestions implements SearchSuggestionRepository {
  final asked = <String>[];
  bool fails = false;

  @override
  Future<List<SearchOption>> suggest(String text) async {
    asked.add(text);
    if (fails) throw StateError('offline');
    return const [
      ProductOption(id: 'p1', name: 'Desk Lamp'),
      ShopOption(sellerId: 's1', shopName: 'Lamp shop'),
    ];
  }
}

class _Recent implements RecentSearchRepository {
  _Recent([this.stored = const []]);

  List<String> stored;

  @override
  Future<List<String>> load() async => stored;

  @override
  Future<void> save(List<String> searches) async => stored = searches;
}
