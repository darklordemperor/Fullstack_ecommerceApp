import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/points/presentation/screens/points_screen.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_image_gallery.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_specifications.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_section_rails.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// A customer reads a product's specifications and sizes, asks a shop that is
/// closed, finds the shop's own section, buys a bundle, cancels it with a
/// reason and looks at their points.
///
/// What the shop set up comes from the API.
Future<void> shopTermsJourney(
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
  Future<Map<String, dynamic>> addProduct(String name, Map<String, Object> details) async {
    final product = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/products',
        data: {
          'name': name,
          'description': 'Isolated Android journey fixture.',
          'category': 'Electronics',
          'price': 500,
          'stock': 10,
          'images': <String>[],
          ...details,
        },
        options: shop,
      ),
    );
    addTearDown(() => api.delete<Object?>('/products/${product['id']}', options: shop));
    return product;
  }

  final shirtName = 'Terms shirt $runId';
  final shirt = await addProduct(shirtName, const {
    'specifications': [
      {'name': 'Material', 'value': 'Cotton'},
    ],
    'size_table': {
      'columns': ['Size', 'Chest (cm)', 'Length (cm)'],
      'rows': [
        ['S', '92', '66'],
        ['L', '108', '72'],
      ],
    },
  });
  final shirtId = shirt['id'] as String;
  final capId = (await addProduct('Terms cap $runId', const {'price': 300}))['id'] as String;
  final bundleId =
      apiPayload<Map<String, dynamic>>(
            await api.post<Object?>(
              '/seller/bundles',
              data: {
                'name': 'Terms set',
                'product_ids': [shirtId, capId],
                'discount_percent': 10,
              },
              options: shop,
            ),
          )['id']
          as String;
  addTearDown(() => api.delete<Object?>('/seller/bundles/$bundleId', options: shop));
  const sectionName = 'Terms picks';
  addTearDown(
    () => api.put<Object?>(
      '/seller/shop-sections',
      data: {'featured': <String>[], 'sections': <Object>[]},
      options: shop,
    ),
  );
  await api.put<Object?>(
    '/seller/shop-sections',
    data: {
      'featured': [shirtId],
      'sections': [
        {
          'name': sectionName,
          'product_ids': [capId],
        },
      ],
    },
    options: shop,
  );
  // Open for one minute, at an hour that is not now in Bangkok.
  final closedHour = (DateTime.now().toUtc().hour + 7 + 12) % 24;
  final hour = '$closedHour'.padLeft(2, '0');
  const answer = 'We are closed now and answer in the morning.';
  Map<String, Object> autoReply({required bool enabled}) => {
    'enabled': enabled,
    'text': answer,
    'opens': '$hour:00',
    'closes': '$hour:01',
  };
  addTearDown(
    () =>
        api.put<Object?>('/seller/chat-auto-reply', data: autoReply(enabled: false), options: shop),
  );
  await api.put<Object?>('/seller/chat-auto-reply', data: autoReply(enabled: true), options: shop);

  final email = 'android-terms$runId@example.com';
  await api.post<Object?>(
    '/auth/register',
    data: {
      'name': 'Android',
      'lastname': 'Terms',
      'age': 30,
      'gender': 'Other',
      'email': email,
      'address': '1 Terms Road Bangkok',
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
      'recipient_name': 'Android Terms',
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
  await tester.pumpWidget(const ProviderScope(child: ShopApp()));
  await binding.convertFlutterSurfaceToImage();
  Future<void> back(Finder expected) => ShoppingTest.back(tester, l10n.navigateBack, expected);

  // The product's facts and sizes.
  await ShoppingTest.signInToApp(tester, email);
  final home = find.byKey(AppWidgetKeys.homeScreen);
  final homeList = find.descendant(of: home, matching: find.byType(Scrollable));
  await ShoppingTest.waitFor(tester, homeList);
  await ShoppingTest.settle(tester);
  final search = find.byKey(AppWidgetKeys.catalogSearchField);
  await tester.scrollUntilVisible(search, -160, scrollable: homeList.first);
  await tester.enterText(search, shirtName);
  await ShoppingTest.dismissKeyboard(tester);
  // What the keyboard's search key does; the test cannot press that one.
  tester.widget<TextField>(search).onSubmitted!(shirtName);
  final result = find.descendant(of: find.byType(Card), matching: find.text(shirtName));
  await ShoppingTest.settle(tester);
  await tester.scrollUntilVisible(result, 160, scrollable: homeList.first);
  await tester.ensureVisible(result.first);
  await ShoppingTest.settle(tester);
  await tester.tap(result.first);
  await ShoppingTest.waitFor(tester, find.byType(ProductImageGallery));
  final sizes = find.byType(SizeTableView);
  await ShoppingTest.reveal(tester, sizes);
  expect(find.text('Cotton'), findsOneWidget);
  expect(find.descendant(of: sizes, matching: find.text('108')), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'product-sizes');
  debugPrint('E2E: a product shows its specifications and sizes');

  // All of the bundle goes into the cart.
  // The related products below are kept alive but not laid out until they are
  // reached, and a finder that skips what is offstage fails on such a list.
  final addAll = find.byKey(AppWidgetKeys.bundleAddAll(bundleId), skipOffstage: false);
  final page = find.byType(CustomScrollView, skipOffstage: false).last;
  for (int step = 0; step < 30 && addAll.evaluate().isEmpty; step++) {
    await tester.drag(page, const Offset(0, -240));
    await ShoppingTest.settle(tester);
  }
  await tester.ensureVisible(addAll);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'bundle-offer');
  await tester.tap(addAll);
  await ShoppingTest.waitApi(
    tester,
    () async => ((await read('/cart', customer))['items'] as List<dynamic>).length == 2,
    'both products of the bundle in the cart',
  );
  debugPrint('E2E: a bundle went into the cart');

  // The shop is closed, so it answers by itself.
  final chatButton = find.byKey(AppWidgetKeys.productChatWithShopButton);
  await ShoppingTest.revealAbove(tester, chatButton);
  await tester.tap(chatButton);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.productTextEntryField));
  await ShoppingTest.fillKey(tester, AppWidgetKeys.productTextEntryField, 'Is it warm?');
  await ShoppingTest.dismissKeyboard(tester);
  final send = find.byKey(AppWidgetKeys.productTextEntrySubmit);
  await tester.ensureVisible(send);
  await ShoppingTest.settle(tester);
  await tester.tap(send);
  await ShoppingTest.waitFor(tester, find.text(answer));
  expect(find.text(l10n.chatAutomatic), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'chat-automatic-answer');
  await back(chatButton);
  debugPrint('E2E: a closed shop answered by itself');

  // The shop's page: featured products first, then its own section.
  final visitShop = find.text(l10n.viewShop);
  await ShoppingTest.reveal(tester, visitShop);
  await tester.tap(visitShop);
  final rail = find.widgetWithText(ShopSectionRail, sectionName);
  await ShoppingTest.waitFor(tester, find.byType(SellerStorefrontScreen));
  await ShoppingTest.revealInList(tester, rail);
  expect(find.byKey(AppWidgetKeys.storefrontProduct(sectionName, capId)), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'shop-section');
  await back(chatButton);
  await back(home);
  debugPrint('E2E: the shop page shows its own section');

  // Ordered before, and left unpaid.
  final unpaid = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/cart/buy-now',
      data: {'product_id': capId, 'quantity': 1},
      options: Options(headers: {...?customer.headers, 'Idempotency-Key': '$email-unpaid'}),
    ),
  );
  final unpaidId = (unpaid['order_ids'] as List<dynamic>).single as String;

  // 10% off 800 baht at checkout.
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navCartTab);
  for (final id in [shirtId, capId]) {
    final box = find.byKey(AppWidgetKeys.cartLineCheckbox('$id:'));
    await ShoppingTest.revealInList(tester, box);
    if (tester.widget<Checkbox>(box).value != true) {
      await tester.tap(box);
      await ShoppingTest.settle(tester);
    }
  }
  final toCheckout = find.byKey(AppWidgetKeys.cartCheckoutButton);
  await ShoppingTest.waitUntil(
    tester,
    () => tester.widget<ButtonStyleButton>(toCheckout).onPressed != null,
    'the cart lines to be read',
  );
  await tester.tap(toCheckout);
  final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
  await ShoppingTest.waitFor(tester, placeOrder);
  final saved = find.byKey(AppWidgetKeys.checkoutBundleRow);
  await ShoppingTest.waitUntil(
    tester,
    () => tester.widget<FilledButton>(placeOrder).onPressed != null,
    'the shipping quote',
  );
  await ShoppingTest.reveal(tester, saved);
  expect(find.descendant(of: saved, matching: find.textContaining('80.00')), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'checkout-bundle');
  await tester.tap(placeOrder);
  await ShoppingTest.waitFor(tester, find.text(l10n.orderDetails));
  await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
  final orders = apiPayload<List<dynamic>>(await api.get<Object?>('/orders', options: customer));
  final order = orders.cast<Map<String, dynamic>>().singleWhere((order) => order['id'] != unpaidId);
  expect(order['subtotal_satang'], 72000);
  debugPrint('E2E: the bundle took 10% off at checkout');

  // An order that is not paid is cancelled, and why.
  await back(find.text(l10n.myOrders));
  await ShoppingTest.openOrder(tester, '#${unpaidId.substring(unpaidId.length - 8)}');
  final cancel = find.byKey(AppWidgetKeys.orderCancelButton);
  await ShoppingTest.waitFor(tester, cancel);
  await ShoppingTest.reveal(tester, cancel);
  await tester.tap(cancel);
  final reason = find.byKey(AppWidgetKeys.orderCancelReason('foundCheaper'));
  await ShoppingTest.waitFor(tester, reason);
  await tester.ensureVisible(reason);
  await ShoppingTest.settle(tester);
  await tester.tap(reason);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'cancel-reason');
  final confirm = find.byKey(AppWidgetKeys.orderCancelConfirmButton);
  await tester.ensureVisible(confirm);
  await ShoppingTest.settle(tester);
  await tester.tap(confirm);
  await ShoppingTest.waitApi(
    tester,
    () async => (await read('/orders/$unpaidId', customer))['cancel_reason'] == 'found_cheaper',
    'the reason on the cancelled order',
  );
  await ShoppingTest.waitUntil(tester, () => cancel.evaluate().isEmpty, 'cancelled order');
  debugPrint('E2E: an order was cancelled with a reason');

  // No points yet, and how to get them.
  await back(find.text(l10n.myOrders));
  await back(home);
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountPointsButton);
  await ShoppingTest.waitFor(tester, find.byType(PointsBalanceCard));
  expect(find.text(l10n.pointsBalance(0)), findsOneWidget);
  expect(find.text(l10n.pointsRules), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'points');
  debugPrint('E2E: the points page explains how points work');
  expect(tester.takeException(), isNull);
}
