import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/delivery_window_line.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/stock_forecast_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_orders_tab.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// A shop looks at how long its stock lasts, finds one order by searching and
/// says how long it delivers. The customer is reminded of the cart they left,
/// buys it and sees the delivery days at checkout and on the order.
///
/// The products, the earlier orders and the cart come from the API.
Future<void> shopAheadJourney(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
) async {
  expect(
    const bool.fromEnvironment('E2E_DISPOSABLE'),
    isTrue,
    reason: 'Run only against the disposable ecommerce-e2e Compose fixture.',
  );
  const language = String.fromEnvironment('E2E_LANGUAGE', defaultValue: 'en');
  final l10n = lookupAppLocalizations(const Locale(language));
  const storage = FlutterSecureStorage();
  final settings = AppSettingsLocalDatasource();
  final previousSettings = await settings.load();
  // Keep the define explicit: analysis without E2E_LANGUAGE sees the default.
  // ignore: avoid_redundant_argument_values
  await settings.save(const AppSettingsState(languageCode: language));
  await storage.deleteAll();
  addTearDown(() async {
    await storage.deleteAll();
    await settings.save(previousSettings);
  });

  final runId = DateTime.now().microsecondsSinceEpoch.toString();
  final api = Dio(ShoppingTest.httpOptions(ApiConstants.baseUrl));
  addTearDown(api.close);
  Future<Options> signIn(String email) async {
    final session = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>('/auth/login', data: {'email': email, 'password': 'abc12345'}),
    );
    return Options(headers: {'Authorization': 'Bearer ${session['token'] as String}'});
  }

  Future<Map<String, dynamic>> read(String path, Options as) async =>
      apiPayload<Map<String, dynamic>>(await api.get<Object?>(path, options: as));

  final shop = await signIn('seller@example.com');
  Future<String> addProduct(String name, int stock) async {
    final product = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/products',
        data: {
          'name': name,
          'description': 'Isolated Android journey fixture.',
          'category': 'Electronics',
          'price': 500,
          'stock': stock,
          'images': <String>[],
        },
        options: shop,
      ),
    );
    final id = product['id'] as String;
    addTearDown(() => api.delete<Object?>('/products/$id', options: shop));
    return id;
  }

  final lampName = 'Ahead lamp $runId';
  final vaseName = 'Ahead vase $runId';
  final lampId = await addProduct(lampName, 6);
  final vaseId = await addProduct(vaseName, 10);

  final email = 'android-ahead$runId@example.com';
  await api.post<Object?>(
    '/auth/register',
    data: {
      'name': 'Android',
      'lastname': 'Ahead',
      'age': 30,
      'gender': 'Other',
      'email': email,
      'address': '1 Ahead Road Bangkok',
      'password': 'abc12345',
      'confirm_password': 'abc12345',
      'accept_privacy_policy': true,
      'privacy_policy_version': privacyPolicyVersion,
    },
  );
  final customer = await signIn(email);
  await api.post<Object?>(
    '/users/me/addresses',
    data: {
      'recipient_name': 'Android Ahead',
      'phone': '0812345678',
      'line1': '99 Sukhumvit Road',
      'line2': '',
      'subdistrict': 'Khlong Toei',
      'district': 'Khlong Toei',
      'province': 'Bangkok',
      'postal_code': '10110',
      'is_default': true,
    },
    options: customer,
  );
  Future<String> buy(String productId, int quantity) async {
    final checkout = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/cart/buy-now',
        data: {'product_id': productId, 'quantity': quantity},
        options: Options(headers: {...?customer.headers, 'Idempotency-Key': '$email-$productId'}),
      ),
    );
    await api.post<Object?>(
      '/payments/mock/confirm',
      data: {'reference': (checkout['payment'] as Map<String, dynamic>)['reference']},
      options: customer,
    );
    return (checkout['order_ids'] as List<dynamic>).single as String;
  }

  await buy(lampId, 4);
  final vaseOrderId = await buy(vaseId, 1);
  // Left alone from here on: the fixture reminds after a minute.
  await api.post<Object?>(
    '/cart/add',
    data: {'product_id': lampId, 'quantity': 1},
    options: customer,
  );

  await tester.pumpWidget(const ProviderScope(child: ShopApp()));
  await binding.convertFlutterSurfaceToImage();
  Future<void> back(Finder expected) => ShoppingTest.back(tester, l10n.navigateBack, expected);

  // Four of six lamps are sold, so they are in the forecast.
  await ShoppingTest.signInToApp(tester, 'seller@example.com');
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountSellerDashboardButton);
  final openForecast = find.byKey(AppWidgetKeys.stockForecastOpen);
  await ShoppingTest.revealInList(tester, openForecast);
  await tester.tap(openForecast);
  final forecast = find.widgetWithText(StockForecastCard, lampName);
  await ShoppingTest.waitFor(tester, find.byType(StockForecastCard));
  await ShoppingTest.settle(tester);
  await tester.scrollUntilVisible(
    forecast,
    160,
    scrollable: find
        .descendant(of: find.byType(StockForecastScreen), matching: find.byType(Scrollable))
        .first,
  );
  await tester.ensureVisible(forecast);
  await ShoppingTest.settle(tester);
  expect(find.descendant(of: forecast, matching: find.textContaining('4')), findsWidgets);
  await ShoppingTest.screenshot(tester, binding, 'stock-forecast');
  await back(openForecast);
  debugPrint('E2E: the stock forecast lists what sells');

  // One of the shop's orders, found by its product.
  final ordersTab = find.descendant(of: find.byType(TabBar), matching: find.text(l10n.orders));
  await tester.ensureVisible(ordersTab);
  await ShoppingTest.settle(tester);
  await tester.tap(ordersTab);
  final search = find.byKey(AppWidgetKeys.orderSearch);
  await ShoppingTest.waitFor(tester, search);
  await ShoppingTest.waitFor(tester, find.byType(SellerOrderCard));
  await ShoppingTest.settle(tester);
  await tester.enterText(search, vaseName);
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.waitUntil(
    tester,
    () =>
        tester
            .widgetList<SellerOrderCard>(find.byType(SellerOrderCard))
            .map((card) => card.order.id)
            .join()
            .endsWith(vaseOrderId) &&
        find.byType(SellerOrderCard).evaluate().length == 1,
    'only the order with the vase',
  );
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'shop-order-search');
  debugPrint('E2E: the shop found one order by its product');

  // One day to pack, two or three to deliver.
  final profileBefore = await read('/seller/profile', shop);
  addTearDown(
    () => api.put<Object?>(
      '/seller/profile',
      data: {...profileBefore, 'packing_days': 0, 'delivery_min_days': 0, 'delivery_max_days': 0},
      options: shop,
    ),
  );
  await tester.tap(find.byTooltip(l10n.editStorefront));
  final packing = find.byKey(AppWidgetKeys.sellerPackingDaysField);
  await ShoppingTest.waitFor(tester, packing);
  for (final (field, days) in const [
    (AppWidgetKeys.sellerPackingDaysField, '1'),
    (AppWidgetKeys.sellerDeliveryMinField, '2'),
    (AppWidgetKeys.sellerDeliveryMaxField, '3'),
  ]) {
    await ShoppingTest.fillKey(tester, field, days);
  }
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.screenshot(tester, binding, 'delivery-days');
  final save = find.text(l10n.saveStorefront);
  await ShoppingTest.reveal(tester, save);
  await tester.tap(save);
  await ShoppingTest.waitApi(
    tester,
    () async => (await read('/seller/profile', shop))['delivery_max_days'] == 3,
    'the delivery days',
  );
  await back(search);
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: the shop says how long it delivers');

  // The customer is reminded of the lamp, and the reminder opens the cart.
  await ShoppingTest.waitApi(
    tester,
    () async {
      final page = await read('/notifications', customer);
      return (page['items'] as List<dynamic>).cast<Map<String, dynamic>>().any(
        (item) => item['type'] == 'cart_reminder',
      );
    },
    'the cart reminder',
    attempts: 400,
  );
  await ShoppingTest.signInToApp(tester, email);
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navNotificationsTab);
  final reminder = find.widgetWithText(NotificationTile, l10n.cartReminderNoticeTitle);
  await ShoppingTest.waitFor(tester, reminder);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'cart-reminder');
  await tester.tap(reminder);
  final line = find.byKey(AppWidgetKeys.cartLineCheckbox('$lampId:'));
  await ShoppingTest.waitFor(tester, find.text(lampName));
  await ShoppingTest.settle(tester);
  if (line.evaluate().isNotEmpty && tester.widget<Checkbox>(line).value != true) {
    await tester.tap(line);
    await ShoppingTest.settle(tester);
  }
  debugPrint('E2E: a reminder opened the cart that was left');

  // The delivery days at checkout, and the same ones on the order.
  final toCheckout = find.byKey(AppWidgetKeys.cartCheckoutButton);
  await ShoppingTest.waitUntil(
    tester,
    () => tester.widget<ButtonStyleButton>(toCheckout).onPressed != null,
    'the cart line to be read',
  );
  await tester.tap(toCheckout);
  final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
  await ShoppingTest.waitFor(tester, placeOrder);
  final days = find.byType(DeliveryWindowLine);
  await ShoppingTest.reveal(tester, days);
  final promised = tester.widget<DeliveryWindowLine>(days).window;
  expect(promised.until.difference(promised.from).inDays, 1);
  await ShoppingTest.screenshot(tester, binding, 'checkout-delivery-days');
  await ShoppingTest.waitUntil(
    tester,
    () => tester.widget<FilledButton>(placeOrder).onPressed != null,
    'the shipping quote',
  );
  await tester.tap(placeOrder);
  await ShoppingTest.waitFor(tester, find.text(l10n.orderDetails));
  await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
  await ShoppingTest.reveal(tester, days);
  final kept = tester.widget<DeliveryWindowLine>(days).window;
  expect((kept.from, kept.until), (promised.from, promised.until));
  await ShoppingTest.screenshot(tester, binding, 'order-delivery-days');
  debugPrint('E2E: the order keeps the delivery days promised at checkout');
  expect(tester.takeException(), isNull);
}
