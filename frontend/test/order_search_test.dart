import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/order/data/repositories/order_repository_impl.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/seller_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_orders_tab.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('orders are searched after a pause, narrowed by status and shown again', (
    tester,
  ) async {
    final asked = <String>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final query = options.queryParameters;
            asked.add('${query['search']} ${query['status']}');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': [
                    if (query['status'] == null)
                      {'id': '000000000000000012345678', 'status': 'delivered'},
                  ],
                },
              ),
            );
          },
        ),
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [orderRepositoryProvider.overrideWithValue(OrderRepositoryImpl(dio))],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OrdersScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    expect(find.text('#12345678'), findsOneWidget);

    await tester.enterText(find.byKey(AppWidgetKeys.orderSearch), 'la');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(AppWidgetKeys.orderSearch), 'lamp ');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpUntilSettled();
    expect(asked, ['null null', 'lamp null']);

    await tester.tap(find.byKey(AppWidgetKeys.orderGroup('toShip')));
    await tester.pumpUntilSettled();
    expect(asked.last, 'lamp paid,processing');
    expect(find.text('No orders match'), findsOneWidget);

    await tester.tap(find.text('Show all orders'));
    await tester.pumpUntilSettled();
    expect(asked.last, 'null null');
    expect(find.text('#12345678'), findsOneWidget);
    expect(find.text('lamp '), findsNothing);
  });

  testWidgets('a shop finds its orders by customer, and the files stay with the list', (
    tester,
  ) async {
    final asked = <String>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final query = options.queryParameters;
            asked.add('${options.path} ${query['search']} ${query['status']}');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': [
                    if (query['status'] == null)
                      {
                        'id': '000000000000000012345678',
                        'status': 'paid',
                        'customer_name': 'Malee',
                      },
                  ],
                },
              ),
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
          home: Scaffold(body: SellerOrdersTab()),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    expect(find.text('#12345678'), findsOneWidget);
    expect(find.text('Product, customer, order or parcel number'), findsOneWidget);

    await tester.enterText(find.byKey(AppWidgetKeys.orderSearch), 'malee');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpUntilSettled();
    expect(asked, ['/seller/orders null null', '/seller/orders malee null']);
    expect(find.byKey(AppWidgetKeys.shipOrdersOpen), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.orderGroup('toShip')));
    await tester.pumpUntilSettled();
    expect(asked.last, '/seller/orders malee paid,processing');
    expect(find.text('No orders match'), findsOneWidget);

    await tester.tap(find.text('Show all orders'));
    await tester.pumpUntilSettled();
    expect(asked.last, '/seller/orders null null');
    expect(find.text('#12345678'), findsOneWidget);
  });
}
