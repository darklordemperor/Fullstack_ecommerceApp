import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('catalog filters do not overflow at compact phone width', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: CatalogToolbar()),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    // Relevance is the default sort; without a search it lists newest first.
    expect(find.text('Most relevant'), findsOneWidget);
    expect(find.text('Any price'), findsOneWidget);

    container
      ..listen(productMinRatingProvider, (_, _) {})
      ..listen(productPageProvider, (_, _) {})
      ..read(productPageProvider.notifier).set(3);
    await tester.tap(find.byKey(AppWidgetKeys.ratingFilter));
    await tester.pumpUntilSettled();
    expect(container.read(productMinRatingProvider), 4);
    expect(container.read(productPageProvider), 1);
    await tester.tap(find.byKey(AppWidgetKeys.ratingFilter));
    await tester.pumpUntilSettled();
    expect(container.read(productMinRatingProvider), isNull);
  });

  testWidgets('catalog filters and paging are fully translated in Thai', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('th'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: Column(
              children: [
                CatalogToolbar(),
                CatalogPagination(
                  page: 1,
                  totalPages: 2,
                  total: 30,
                  hasPrevious: false,
                  hasNext: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sort'), findsNothing);
    expect(find.text('Price'), findsNothing);
    expect(find.text('ราคา'), findsOneWidget);
    expect(find.byTooltip('Previous page'), findsNothing);
    expect(find.byTooltip('Next page'), findsNothing);
    expect(find.textContaining('Page 1 of 2'), findsNothing);
    expect(find.text('หน้า 1 จาก 2 • สินค้า 30 รายการ'), findsOneWidget);

    await tester.tap(find.text('เกี่ยวข้องที่สุด'));
    await tester.pumpUntilSettled();
    expect(find.textContaining('low to high'), findsNothing);
    expect(find.textContaining('high to low'), findsNothing);
    // Choosing the current sort again closes the menu without a change.
    await tester.tap(find.text('เกี่ยวข้องที่สุด').last);
    await tester.pumpUntilSettled();

    await tester.tap(find.text('ทุกช่วงราคา'));
    await tester.pumpUntilSettled();
    expect(find.textContaining('Under'), findsNothing);
    expect(find.textContaining('Over'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
