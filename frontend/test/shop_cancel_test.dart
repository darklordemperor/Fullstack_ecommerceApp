import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/seller_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_orders_tab.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/l10n/app_localizations_th.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

void main() {
  testWidgets('the owner cancels a paid order with a reason, in Thai at 200%', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sent = await _pump(tester, const ShopWork(), locale: const Locale('th'), textScale: 2);

    expect(find.byKey(AppWidgetKeys.shopCancelOrder('shipped')), findsNothing);
    await _tap(tester, AppWidgetKeys.shopCancelOrder('paid'));
    // Nothing happens without a reason.
    await _tap(tester, AppWidgetKeys.orderCancelConfirmButton);
    expect(sent, isEmpty);

    await _tap(tester, AppWidgetKeys.orderCancelReason('outOfStock'));
    expect(find.textContaining('จำนวนสต็อกจะเพิ่มกลับเข้าไป'), findsOneWidget);
    await _tap(tester, AppWidgetKeys.orderCancelConfirmButton);
    expect(sent, ['/seller/orders/paid/cancel {reason: out_of_stock}']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the owner cancels some products of an order, in Thai at 200%', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sent = await _pump(tester, const ShopWork(), locale: const Locale('th'), textScale: 2);

    await tester.scrollUntilVisible(
      find.byKey(AppWidgetKeys.shopCancelOrder('two')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, AppWidgetKeys.shopCancelOrder('two'));
    expect(find.textContaining('เงินคืนเต็มจำนวน'), findsOneWidget);
    await _tap(tester, AppWidgetKeys.orderCancelReason('outOfStock'));
    await _tap(tester, AppWidgetKeys.shopCancelLine(0));
    await _tap(tester, AppWidgetKeys.shopCancelLine(1));
    // Nothing is chosen, so there is nothing to cancel.
    await _tap(tester, AppWidgetKeys.orderCancelConfirmButton);
    expect(sent, isEmpty);

    await _tap(tester, AppWidgetKeys.shopCancelLine(1));
    expect(find.textContaining('ส่วนที่เหลือให้จัดส่งตามปกติ'), findsOneWidget);
    await _tap(tester, AppWidgetKeys.orderCancelConfirmButton);
    const body = '{reason: out_of_stock, items: [{product_id: p2, variant_id: red}]}';
    expect(sent, ['/seller/orders/two/cancel $body']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('staff cannot cancel a paid order', (tester) async {
    await _pump(
      tester,
      const ShopWork(
        membership: ShopStaffMember(
          id: 'm1',
          shopName: 'Lamp Shop',
          name: 'Malee',
          email: 'malee@example.com',
          permissions: {.orders},
          active: true,
        ),
      ),
    );
    expect(find.byKey(AppWidgetKeys.shopCancelOrder('paid')), findsNothing);
  });

  test('the customer reads who cancelled and opens the order', () {
    final notice = AppNotificationModel.fromJson({
      'type': 'order_cancelled',
      'data': {'order_id': 'o1', 'order_number': '01234567', 'shop': 'Lamp Shop'},
    });
    final (_, body) = notificationText(AppLocalizationsTh(), notice);
    expect(body, 'Lamp Shop ยกเลิกคำสั่งซื้อ #01234567 แล้ว คุณจะได้เงินคืนเต็มจำนวน');
    final part = AppNotificationModel.fromJson({
      'type': 'order_cancelled',
      'data': {
        'order_id': 'o2',
        'order_number': '89abcdef',
        'split_from_number': '01234567',
        'shop': 'Lamp Shop',
      },
    });
    final (_, partBody) = notificationText(AppLocalizationsTh(), part);
    expect(partBody, contains('บางรายการในคำสั่งซื้อ #01234567'));
    expect(
      PushTarget.fromData(const {'type': 'order_cancelled', 'order_id': 'o1'}),
      const OrderPushTarget('o1'),
    );
  });
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpUntilSettled();
  await tester.tap(find.byKey(key), warnIfMissed: false);
  await tester.pumpUntilSettled();
}

/// Shows a paid and a shipped order; returns what is sent to the API.
Future<List<String>> _pump(
  WidgetTester tester,
  ShopWork work, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  final sent = <String>[];
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.method == 'POST') sent.add('${options.path} ${options.data}');
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'data': [
                  {'id': 'paid', 'status': 'paid', 'customer_name': 'Malee'},
                  {'id': 'shipped', 'status': 'shipped', 'customer_name': 'Malee'},
                  {
                    'id': 'two',
                    'status': 'processing',
                    'customer_name': 'Malee',
                    'items': [
                      {'product_id': 'p1', 'name': 'Lamp', 'quantity': 1},
                      {
                        'product_id': 'p2',
                        'variant_id': 'red',
                        'variant_name': 'Red',
                        'name': 'Chair',
                        'quantity': 2,
                      },
                    ],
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
      overrides: [
        sellerRepositoryProvider.overrideWithValue(SellerRepositoryImpl(dio)),
        myShopWorkProvider.overrideWithBuild((_, _) => work),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: SellerOrdersTab()),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  return sent;
}
