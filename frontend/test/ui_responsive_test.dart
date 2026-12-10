import 'dart:math' as math;

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/core/theme/app_visuals.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/product_question_fakes.dart';
import 'helpers/responsive_fixtures.dart';

void main() {
  final scenarios = [
    (size: const Size(320, 640), scale: 1.0, language: 'en', dark: false),
    (size: const Size(320, 640), scale: 2.0, language: 'th', dark: false),
    (size: const Size(390, 844), scale: 2.0, language: 'en', dark: false),
    (size: const Size(768, 1024), scale: 2.0, language: 'th', dark: true),
    (size: const Size(840, 900), scale: 2.0, language: 'en', dark: false),
    (size: const Size(1440, 900), scale: 1.0, language: 'en', dark: false),
    (size: const Size(1440, 900), scale: 2.0, language: 'th', dark: true),
    (size: const Size(640, 320), scale: 2.0, language: 'th', dark: false),
  ];
  for (final scenario in scenarios) {
    for (final screen in ['product', 'cart', 'catalog']) {
      testWidgets('$screen fits $scenario', (tester) async {
        tester.view.physicalSize = scenario.size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final container = ProviderContainer.test(
          overrides: [
            authProvider.overrideWith(SignedOutAuthStub.new),
            appSettingsProvider.overrideWith(() => SettingsStub(scenario.language)),
            cartProvider.overrideWith(CartStub.new),
            productDetailProvider(product.id).overrideWith((ref) async => product),
            productQuestionRepositoryProvider.overrideWithValue(FakeProductQuestionRepository()),
            productsProvider.overrideWith(
              (ref) async => const ProductPageModel(items: [product], meta: PageMetaModel.empty),
            ),
            recentlyViewedProvider.overrideWith((ref) async => [product]),
            notificationsProvider.overrideWith(
              (ref) async =>
                  const NotificationPageModel(items: [], meta: PageMetaModel.empty, unreadCount: 0),
            ),
            reviewsProvider(product.id).overrideWith(
              (ref) async =>
                  const ReviewPageModel(items: [], meta: PageMetaModel.empty, average: 0, count: 0),
            ),
            productSellerSummaryProvider(product.sellerId).overrideWith(SellerSummaryStub.new),
          ],
        );
        final home = switch (screen) {
          'product' => ProductDetailScreen(id: product.id),
          'cart' => const CartScreen(),
          _ => const HomeScreen(),
        };
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: scenario.dark ? AppTheme.dark() : AppTheme.light(),
              locale: Locale(scenario.language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data:
                    MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scenario.scale)),
                child: child!,
              ),
              home: home,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (screen == 'catalog') {
          await tester.scrollUntilVisible(
            find.byTooltip(scenario.language == 'th' ? 'หน้าถัดไป' : 'Next page'),
            250,
            scrollable: find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        if (screen == 'product' && scenario.size.width >= 840) {
          expect(tester.getTopLeft(find.text(product.name)).dy, lessThan(160));
        }
        if (screen == 'cart') {
          await tester.tap(find.byType(Checkbox).first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final checkout = find.widgetWithText(
            FilledButton,
            scenario.language == 'th' ? 'ชำระเงิน (1)' : 'Checkout (1)',
          );
          expect(checkout, findsOneWidget);
          expect(tester.getBottomRight(checkout).dy, lessThanOrEqualTo(scenario.size.height));
        }
      });
    }
  }
  test('theme primary text and filled controls have accessible contrast', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      expect(
        contrast(theme.colorScheme.primary, theme.colorScheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      final style = theme.elevatedButtonTheme.style!;
      expect(
        contrast(style.foregroundColor!.resolve({})!, style.backgroundColor!.resolve({})!),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  test('labels stay readable on every stop of the brand and accent gradients', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final visuals = theme.extension<AppVisuals>();
      expect(visuals, isNotNull, reason: 'both themes register AppVisuals');
      if (visuals == null) return;
      for (final stop in [...visuals.brandGradient.colors, ...visuals.accentGradient.colors]) {
        expect(
          contrast(visuals.onBrand, stop),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} label on $stop',
        );
      }
      for (final stop in visuals.dangerGradient.colors) {
        expect(
          contrast(visuals.onDanger, stop),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} danger label on $stop',
        );
      }
      // Body text on the soft hero panel.
      for (final stop in visuals.heroGradient.colors) {
        expect(
          contrast(theme.colorScheme.onSurface, stop),
          greaterThanOrEqualTo(4.5),
          reason: '${theme.brightness} body text on $stop',
        );
      }
    }
  });
}

double contrast(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  return (math.max(a, b) + .05) / (math.min(a, b) + .05);
}
