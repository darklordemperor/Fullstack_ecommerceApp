import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_sections_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_sections_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_sections_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_sections_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_section_rails.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

final _products = [
  for (final (id, name) in [('mug', 'Mug'), ('bowl', 'Bowl')])
    ProductModel.fromJson({'id': id, 'name': name, 'price': 90, 'stock': 3, 'category': 'Home'}),
];

class _FakeSections implements ShopSectionsRepository {
  ShopSectionsModel saved = const ShopSectionsModel();
  Exception? failure;

  @override
  Future<ShopSectionsModel> mine() async => saved;

  @override
  Future<ShopSectionsModel> save(ShopSectionsModel sections) async {
    if (failure case final error?) throw error;
    return saved = ShopSectionsModel(
      featured: sections.featured,
      sections: sections.sections,
      products: {for (final product in _products) product.id: product},
    );
  }

  @override
  Future<ShopSectionsView> ofShop(String sellerKey) async => .fromJson(const {
    'featured': [
      {'id': 'mug', 'name': 'Mug'},
    ],
    'sections': [
      {
        'name': 'ของขวัญสำหรับคนพิเศษในทุกเทศกาล',
        'products': [
          {'id': 'bowl', 'name': 'Bowl'},
        ],
      },
    ],
  });
}

Future<void> _pump(
  WidgetTester tester,
  _FakeSections repository,
  Widget home, {
  String language = 'en',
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
        shopSectionsRepositoryProvider.overrideWithValue(repository),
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

Future<void> _addSection(WidgetTester tester, String name) async {
  await _tap(tester, find.byKey(AppWidgetKeys.shopSectionAdd));
  await tester.enterText(find.byKey(AppWidgetKeys.shopSectionName), name);
  await _tap(tester, find.byKey(AppWidgetKeys.shopSectionNameSave));
}

void main() {
  testWidgets('a shop features products and arranges its sections', (tester) async {
    final repository = _FakeSections();
    await _pump(tester, repository, const ShopSectionsScreen());

    await _tap(tester, find.text('Choose products'));
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionProduct('bowl')));
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionProduct('mug')));
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionProductsSave));
    expect(repository.saved.featured, ['bowl', 'mug'], reason: 'in the order they were chosen');
    expect(find.text('Bowl, Mug'), findsOneWidget);

    await _addSection(tester, ' Gifts ');
    await _addSection(tester, 'gifts');
    expect(find.text('Another section has this name.'), findsOneWidget);
    await tester.enterText(find.byKey(AppWidgetKeys.shopSectionName), 'New');
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionNameSave));
    await _tap(tester, find.byTooltip('Move up'));
    expect([for (final section in repository.saved.sections) section.name], ['New', 'Gifts']);

    await _tap(tester, find.byTooltip('Remove section').first);
    await _tap(tester, find.text('Remove'));
    expect(repository.saved.sections.single.name, 'Gifts');

    repository.failure = Exception('offline');
    await _tap(tester, find.byTooltip('Rename section'));
    await tester.enterText(find.byKey(AppWidgetKeys.shopSectionName), 'Presents');
    await _tap(tester, find.byKey(AppWidgetKeys.shopSectionNameSave));
    expect(find.text('Gifts'), findsOneWidget, reason: 'what was not saved is not shown');
  });

  testWidgets('shoppers see them on the shop page, long Thai names included', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    String? opened;
    await _pump(
      tester,
      _FakeSections(),
      Scaffold(
        body: SingleChildScrollView(
          child: ShopSectionRails(sellerKey: 'shop', onProductTap: (id) => opened = id),
        ),
      ),
      language: 'th',
    );
    expect(find.text('สินค้าแนะนำของร้าน'), findsOneWidget);
    expect(find.textContaining('ของขวัญสำหรับ'), findsOneWidget);
    await _tap(tester, find.text('Mug'));
    expect(opened, 'mug');
  });
}
