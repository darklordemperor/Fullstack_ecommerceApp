import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/seller_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/stock_forecast_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  Future<void> pump(WidgetTester tester, List<Map<String, Object>> rows) async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, '/seller/stock-forecast');
            handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: {'data': rows}),
            );
          },
        ),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sellerRepositoryProvider.overrideWithValue(SellerRepositoryImpl(dio))],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StockForecastScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();
  }

  Map<String, Object> row(String name, String variant, int stock, int units, int days, int left) =>
      {
        'product_id': name,
        'variant_id': variant,
        'product_name': name,
        'variant_name': variant,
        'stock': stock,
        'units_sold': units,
        'sold_in_days': days,
        'days_left': left,
      };

  testWidgets('says how long each product lasts and warns about the next ones', (tester) async {
    await pump(tester, [
      row('Lamp', '', 0, 4, 30, 0),
      row('Shirt', 'Red', 1, 60, 30, 0),
      row('Vase', '', 20, 1, 1, 20),
    ]);
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.text('Shirt · Red'), findsOneWidget);
    expect(find.text('Gone within a day'), findsOneWidget);
    expect(find.text('20 in stock · 1 sold in 1 day'), findsOneWidget);

    final error = Theme.of(tester.element(find.text('Vase'))).colorScheme.error;
    expect(tester.widget<Text>(find.text('Gone within a day')).style?.color, error);
    expect(tester.widget<Text>(find.text('About 20 days left')).style?.color, isNot(error));
  });

  testWidgets('a shop without sales is told why the page is empty', (tester) async {
    await pump(tester, const []);
    expect(find.text('Nothing to forecast yet'), findsOneWidget);
  });
}
