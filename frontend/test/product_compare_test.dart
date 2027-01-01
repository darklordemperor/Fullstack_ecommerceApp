import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_comparison_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_compare_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_compare_button.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

final ProductModel _lamp = .fromJson({
  'id': 'lamp',
  'name': 'Reading lamp',
  'seller_name': 'Lamp Shop',
  'price_satang': 59000,
  'stock': 4,
  'category': 'Home',
  'rating_average': 4.5,
  'rating_count': 12,
  'specifications': [
    {'name': 'Material', 'value': 'Oak'},
    {'name': 'Weight', 'value': '2 kg'},
  ],
});

final ProductModel _shirt = .fromJson({
  'id': 'shirt',
  'name': 'Linen shirt',
  'seller_name': 'Shirt Shop',
  'price_satang': 30000,
  'stock': 0,
  'category': 'Fashion',
  'specifications': [
    {'name': 'material', 'value': 'Linen'},
  ],
  'variants': [
    {'id': 's', 'name': 'Size S', 'price_satang': 30000, 'stock': 0, 'active': true},
    {'id': 'l', 'name': 'Size L', 'price_satang': 35000, 'stock': 0, 'active': true},
    {'id': 'x', 'name': 'Size X', 'price_satang': 90000, 'stock': 0, 'active': false},
  ],
});

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget page, {
  List<String> chosen = const [],
  String language = 'en',
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer.test(
    overrides: [
      authProvider.overrideWith(SignedInAuthStub.new),
      appSettingsProvider.overrideWith(() => SettingsStub(language)),
      productDetailProvider('lamp').overrideWith((ref) async => _lamp),
      productDetailProvider('shirt').overrideWith((ref) async => _shirt),
      productDetailProvider('gone').overrideWith((ref) => throw StateError('gone')),
    ],
  );
  chosen.forEach(container.read(productComparisonProvider.notifier).toggle);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  await tester.pumpUntilSettled();
  return container;
}

void main() {
  testWidgets('products stand beside each other and can be taken out', (tester) async {
    final container = await _pump(
      tester,
      const ProductCompareScreen(),
      chosen: ['lamp', 'shirt', 'gone'],
    );

    expect(find.text('Reading lamp'), findsOneWidget);
    expect(find.textContaining('590'), findsOneWidget);
    expect(find.textContaining(RegExp('300.*–.*350')), findsOneWidget);
    expect(find.text('★ 4.5 (12)'), findsOneWidget);
    expect(find.text('No ratings yet'), findsOneWidget);
    expect(find.text('Out of stock'), findsOneWidget);
    expect(find.text('Size S, Size L'), findsOneWidget, reason: 'options off sale stay out');
    expect(find.text('Could not be loaded'), findsOneWidget);
    // One line per fact, whatever case the shops wrote its name in.
    expect(find.text('Material'), findsNWidgets(3));
    expect(find.text('Oak'), findsOneWidget);
    expect(find.text('Linen'), findsOneWidget);
    expect(find.text('2 kg'), findsOneWidget);

    await tester.tap(find.byTooltip('Take Reading lamp out of the comparison'));
    await tester.pumpUntilSettled();
    expect(container.read(productComparisonProvider), ['shirt', 'gone']);

    await tester.tap(find.byTooltip('Take out all products'));
    await tester.pumpUntilSettled();
    expect(find.text('Nothing to compare yet'), findsOneWidget);
  });

  testWidgets('the comparison fits Thai at twice the text size', (tester) async {
    await _pump(
      tester,
      const ProductCompareScreen(),
      chosen: ['lamp', 'shirt'],
      language: 'th',
      textScale: 2,
    );
    expect(find.text('ยังไม่มีคะแนน'), findsOneWidget);
  });

  testWidgets('a fifth product has to wait for a free place', (tester) async {
    final container = await _pump(
      tester,
      const Scaffold(body: ProductCompareButton(productId: 'lamp')),
      chosen: ['a', 'b', 'c'],
    );
    final toggle = find.byKey(AppWidgetKeys.productCompareToggle);

    await tester.tap(toggle);
    await tester.pumpUntilSettled();
    expect(find.text('Compare 4 products'), findsOneWidget);

    await tester.tap(toggle);
    container.read(productComparisonProvider.notifier).toggle('d');
    await tester.pumpUntilSettled();
    await tester.tap(toggle);
    await tester.pumpUntilSettled();
    expect(find.textContaining('4 products at a time'), findsOneWidget);
    expect(container.read(productComparisonProvider), ['a', 'b', 'c', 'd']);
  });
}
