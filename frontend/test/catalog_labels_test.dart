import 'dart:io';

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

/// Both bugs were a label wrapping onto a second line its box hid: the Sort
/// field showed only "Most" of "Most relevant", and on the web the Thai
/// "อาหาร" chip lost its last letter to the chip's overflow fade. Labels
/// there stay on one line, and chip labels are drawn whole, never faded.
void main() {
  setUp(() {
    final cache = Directory.systemTemp.createTempSync('catalog-labels-image-cache');
    addTearDown(() => cache.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cache.path,
    );
  });

  for (final language in ['en', 'th']) {
    testWidgets('catalog chips and sort/price values stay on one line ($language)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(SignedInAuthStub.new),
            appSettingsProvider.overrideWith(() => SettingsStub(language)),
            cartProvider.overrideWith(CartStub.new),
            productsProvider.overrideWith(
              (ref) async => const ProductPageModel(items: [product], meta: .empty),
            ),
            recentlyViewedProvider.overrideWith((ref) async => const []),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpUntilSettled();
      final l10n = lookupAppLocalizations(Locale(language));

      // Every category chip label is a single line that never wraps.
      final chipLabels = find.descendant(of: find.byType(ChoiceChip), matching: find.byType(Text));
      expect(chipLabels, findsWidgets);
      for (final label in tester.widgetList<Text>(chipLabels)) {
        expect(label.maxLines, 1, reason: '${label.data}');
        expect(label.softWrap, isFalse, reason: '${label.data}');
        expect(label.overflow, TextOverflow.visible, reason: '${label.data}');
      }

      // The chosen sort and price values: one line, at body size.
      for (final value in [l10n.sortMostRelevant, l10n.anyPrice]) {
        final shown = find.descendant(
          of: find.byType(CatalogToolbar),
          matching: find.widgetWithText(CatalogMenuLabel, value),
        );
        expect(shown, findsWidgets, reason: value);
        final text = tester.widget<Text>(
          find.descendant(of: shown.first, matching: find.byType(Text)),
        );
        expect(text.maxLines, 1, reason: value);
        expect(text.overflow, TextOverflow.ellipsis, reason: value);
      }
      final dropdowns = tester.widgetList<DropdownButton<Object?>>(
        find.byWidgetPredicate((widget) => widget is DropdownButton),
      );
      final bodySize = Theme.of(tester.element(find.byType(CatalogToolbar)))
          .textTheme
          .bodyMedium
          ?.fontSize;
      expect(bodySize, isNotNull);
      for (final dropdown in dropdowns) {
        expect(dropdown.style?.fontSize, bodySize);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
