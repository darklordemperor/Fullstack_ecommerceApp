import 'dart:async';

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/opened_product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_preview_body.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_reviews_section.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/product_question_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

const _product = ProductModel(
  id: 'lamp',
  sellerId: 'seller',
  sellerName: 'Shop',
  name: 'Reading lamp',
  description: 'Warm light.',
  price: 590,
  stock: 4,
  category: 'Home',
  images: [],
);

void main() {
  late Completer<ProductModel> loading;
  late int reviewReads;
  late ProviderContainer container;

  Future<void> open(WidgetTester tester, {ProductPreview? preview}) async {
    tester.view
      ..physicalSize = const Size(400, 480)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    loading = .new();
    reviewReads = 0;
    container = .test(
      overrides: [
        authProvider.overrideWith(SignedOutAuthStub.new),
        appSettingsProvider.overrideWith(() => SettingsStub('en')),
        cartProvider.overrideWith(CartStub.new),
        productDetailProvider(_product.id).overrideWith((ref) => loading.future),
        productQuestionRepositoryProvider.overrideWithValue(FakeProductQuestionRepository()),
        reviewsProvider(_product.id).overrideWith((ref) async {
          reviewReads++;
          return const ReviewPageModel(items: [], meta: .empty, average: 0, count: 0);
        }),
        productSellerSummaryProvider(_product.sellerId).overrideWith(SellerSummaryStub.new),
      ],
    );
    if (preview != null) container.read(openedProductProvider.notifier).open(preview);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductDetailScreen(id: _product.id),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows what its card showed until the product is there', (tester) async {
    await open(
      tester,
      preview: const ProductPreview(id: 'lamp', name: 'Reading lamp', image: '', price: 490),
    );
    expect(find.text('Reading lamp'), findsOneWidget);
    expect(find.textContaining('490'), findsOneWidget);
    expect(find.text('Warm light.'), findsNothing);

    loading.complete(_product);
    await tester.pumpUntilSettled();
    expect(find.byType(ProductPreviewBody), findsNothing);
    expect(find.textContaining('590'), findsWidgets);
  });

  testWidgets('never shows the card of another product', (tester) async {
    await open(
      tester,
      preview: const ProductPreview(id: 'mug', name: 'Tea mug', image: '', price: 90),
    );
    expect(find.byType(AppSkeletonDetail), findsOneWidget);
    expect(find.text('Tea mug'), findsNothing);
  });

  testWidgets('loads the reviews once, when the reader gets to them', (tester) async {
    await open(tester);
    loading.complete(_product);
    await tester.pumpUntilSettled();
    expect(reviewReads, 0);

    final page = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.byType(ProductReviewsSection), 200, scrollable: page);
    await tester.pumpUntilSettled();
    expect(reviewReads, 1);

    await tester.drag(page, const Offset(0, 3000));
    await tester.pumpUntilSettled();
    await tester.scrollUntilVisible(find.byType(ProductReviewsSection), 200, scrollable: page);
    await tester.pumpUntilSettled();
    expect(reviewReads, 1);
  });
}
