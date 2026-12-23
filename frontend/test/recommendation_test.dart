import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/recommendation/domain/entities/related_products.dart';
import 'package:ecommerce_frontend/features/recommendation/presentation/providers/recommendation_provider.dart';
import 'package:ecommerce_frontend/features/recommendation/presentation/widgets/recommendation_sections.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  testWidgets('a product page shows both rows, without the own products', (tester) async {
    await _pump(tester, const RelatedProductsSection(productId: 'lamp'), [
      relatedProductsProvider('lamp').overrideWith(
        (ref) async => RelatedProducts.fromJson({
          'bought_together': [_product('Bulb'), _product('Mine', seller: 'me')],
          'similar': [_product('Torch')],
        }),
      ),
    ]);
    expect(find.text('Often bought together'), findsOneWidget);
    expect(find.text('Similar products'), findsOneWidget);
    expect(find.text('Bulb'), findsOneWidget);
    expect(find.text('Torch'), findsOneWidget);
    expect(find.text('Mine'), findsNothing);
  });

  testWidgets('no titles without suggestions or when they fail to load', (tester) async {
    await _pump(
      tester,
      const Column(
        children: [
          RecommendedForYouSection(),
          RelatedProductsSection(productId: 'lamp'),
        ],
      ),
      [
        recommendationsProvider.overrideWith((ref) async => const <ProductModel>[]),
        relatedProductsProvider('lamp').overrideWith((ref) => throw StateError('offline')),
      ],
    );
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('home suggestions fit with large text', (tester) async {
    await _pump(tester, const RecommendedForYouSection(), [
      recommendationsProvider.overrideWith((ref) async => [.fromJson(_product('Bulb'))]),
    ], textScale: 2);
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Map<String, dynamic> _product(String name, {String seller = 'shop'}) => {
  'id': name,
  'name': name,
  'seller_id': seller,
  'category': 'Electronics',
  'price': 100,
  'stock': 2,
};

Future<void> _pump(
  WidgetTester tester,
  Widget child,
  List<Override> overrides, {
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        authProvider.overrideWith(_Me.new),
        ...overrides,
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

class _Me extends Auth {
  @override
  AuthState build() => Authenticated(.fromJson(const {'id': 'me', 'name': 'Me'}));
}
