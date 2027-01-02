import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_image_gallery.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/parcel_carrier_field.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// A customer compares two products, sends an order to another address and
/// adds photos to a return and a support request. The shop then sets a
/// quantity discount, ships the order from the list and tells its followers
/// about a product, which the customer reads.
///
/// The products, the orders, the return and the request come from the API.
Future<void> shopReachJourney(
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
  Future<Map<String, dynamic>> addProduct(Map<String, Object?> details) async {
    final product = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/products',
        data: {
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

  final mug = await addProduct({'name': 'Reach mug $runId'});
  final mugId = mug['id'] as String;
  final bowlId = (await addProduct({'name': 'Reach bowl $runId', 'price': 700}))['id'] as String;
  final sellerId = mug['seller_id'] as String;

  final email = 'android-reach$runId@example.com';
  await api.post<Object?>(
    '/auth/register',
    data: {
      'name': 'Android',
      'lastname': 'Reach',
      'age': 30,
      'gender': 'Other',
      'email': email,
      'address': '1 Reach Road Bangkok',
      'password': 'abc12345',
      'confirm_password': 'abc12345',
      'accept_privacy_policy': true,
      'privacy_policy_version': privacyPolicyVersion,
    },
  );
  final customer = await signIn(email);
  Future<String> address(String line, {required bool byDefault}) async =>
      apiPayload<Map<String, dynamic>>(
            await api.post<Object?>(
              '/users/me/addresses',
              data: {
                'recipient_name': 'Android Reach',
                'phone': '0812345678',
                'line1': line,
                'line2': '',
                'subdistrict': 'Khlong Toei',
                'district': 'Khlong Toei',
                'province': 'Bangkok',
                'postal_code': '10110',
                'is_default': byDefault,
              },
              options: customer,
            ),
          )['id']
          as String;
  await address('99 Sukhumvit Road', byDefault: true);
  final officeId = await address('7 Office Lane', byDefault: false);

  Future<String> buy(String productId, int quantity) async {
    final checkout = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/cart/buy-now',
        data: {'product_id': productId, 'quantity': quantity},
        options: Options(
          headers: {...?customer.headers, 'Idempotency-Key': '$email-$productId-$quantity'},
        ),
      ),
    );
    await api.post<Object?>(
      '/payments/mock/confirm',
      data: {'reference': (checkout['payment'] as Map<String, dynamic>)['reference']},
      options: customer,
    );
    return (checkout['order_ids'] as List<dynamic>).single as String;
  }

  final deliveredId = await buy(bowlId, 1);
  for (final step in [
    {'status': 'processing'},
    {'status': 'shipped', 'tracking_carrier': 'Kerry', 'tracking_number': 'KER-E2E-4'},
    {'status': 'delivered'},
  ]) {
    await api.put<Object?>('/seller/orders/$deliveredId/fulfillment', data: step, options: shop);
  }
  final returnId = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/orders/$deliveredId/returns',
      data: {'kind': 'refund', 'reason': 'damaged', 'note': 'The rim arrived chipped.'},
      options: customer,
    ),
  )['id'];
  const ticketSubject = 'A chipped bowl';
  await api.post<Object?>(
    '/support/tickets',
    data: {'category': 'order', 'subject': ticketSubject, 'message': 'The rim is chipped, see it.'},
    options: customer,
  );
  final waitingId = await buy(mugId, 1);
  await api.put<Object?>('/sellers/$sellerId/follow', options: customer);

  final photo = await ShoppingTest.devicePhoto();
  final previousPicker = ImagePickerPlatform.instance;
  ImagePickerPlatform.instance = DevicePhotoPicker(photo.path);
  addTearDown(() => ImagePickerPlatform.instance = previousPicker);

  await tester.pumpWidget(const ProviderScope(child: ShopApp()));
  await binding.convertFlutterSurfaceToImage();
  Future<void> back(Finder expected) => ShoppingTest.back(tester, l10n.navigateBack, expected);
  Future<void> openAccount() async {
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  }

  // Both products side by side.
  await ShoppingTest.signInToApp(tester, email);
  final home = find.byKey(AppWidgetKeys.homeScreen);
  for (final name in ['Reach mug $runId', 'Reach bowl $runId']) {
    final search = find.byKey(AppWidgetKeys.catalogSearchField);
    await ShoppingTest.waitFor(
      tester,
      find.descendant(of: home, matching: find.byType(Scrollable)),
    );
    await ShoppingTest.settle(tester);
    // Back from the first product the list is still scrolled, and a list
    // does not build what is far above.
    await tester.scrollUntilVisible(
      search,
      -160,
      scrollable: find.descendant(of: home, matching: find.byType(Scrollable)).first,
    );
    await tester.enterText(search, name);
    await ShoppingTest.dismissKeyboard(tester);
    // What the keyboard's search key does; the test cannot press that one.
    tester.widget<TextField>(search).onSubmitted!(name);
    final result = find.descendant(of: find.byType(Card), matching: find.text(name));
    // The product viewed first adds a row above the results, which then
    // start below the screen.
    await ShoppingTest.settle(tester);
    await tester.scrollUntilVisible(
      result,
      160,
      scrollable: find.descendant(of: home, matching: find.byType(Scrollable)).first,
    );
    await tester.ensureVisible(result.first);
    await ShoppingTest.settle(tester);
    await tester.tap(result.first);
    await ShoppingTest.waitFor(tester, find.byType(ProductImageGallery));
    final compare = find.byKey(AppWidgetKeys.productCompareToggle);
    await ShoppingTest.reveal(tester, compare);
    await tester.tap(compare);
    await ShoppingTest.settle(tester);
    if (name.startsWith('Reach mug')) await back(home);
  }
  final openCompare = find.byKey(AppWidgetKeys.productCompareOpen);
  await ShoppingTest.reveal(tester, openCompare);
  await tester.tap(openCompare);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.comparedProduct(mugId)));
  expect(find.byKey(AppWidgetKeys.comparedProduct(bowlId)), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'compare-products');
  await back(openCompare);
  await back(home);
  debugPrint('E2E: two products compared side by side');

  // The order goes to the office instead.
  await openAccount();
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountOrdersButton);
  await ShoppingTest.openOrder(tester, '#${waitingId.substring(waitingId.length - 8)}');
  final changeAddress = find.byKey(AppWidgetKeys.orderChangeAddressButton);
  await ShoppingTest.reveal(tester, changeAddress);
  await tester.tap(changeAddress);
  final office = find.byKey(AppWidgetKeys.checkoutAddressOption(officeId));
  await ShoppingTest.waitFor(tester, office);
  await tester.ensureVisible(office);
  await ShoppingTest.settle(tester);
  await tester.tap(office);
  await ShoppingTest.waitApi(tester, () async {
    final order = await read('/orders/$waitingId', customer);
    return (order['shipping_address'] as Map<String, dynamic>)['line1'] == '7 Office Lane';
  }, 'the order sent to the office');
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'order-address-changed');
  await back(find.byType(OrdersScreen));
  await back(find.byType(ProfileScreen));
  debugPrint('E2E: an order sent to another address');

  // A photo with the return, and one with the support request.
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountReturnsButton);
  final addPhoto = find.byKey(AppWidgetKeys.returnAction(returnId as String, 'photo'));
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.returnCard(returnId)));
  await ShoppingTest.reveal(tester, addPhoto);
  await tester.tap(addPhoto);
  await ShoppingTest.waitApi(tester, () async {
    final page = apiPayload<List<dynamic>>(await api.get<Object?>('/returns', options: customer));
    return ((page.single as Map<String, dynamic>)['photos'] as List<dynamic>? ?? []).length == 1;
  }, 'the photo with the return');
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'return-photo');
  await back(find.byType(ProfileScreen));
  final support = find.text(l10n.customerSupportMenu);
  await tester.scrollUntilVisible(
    support,
    160,
    scrollable: find
        .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
        .first,
  );
  await tester.ensureVisible(support);
  await ShoppingTest.settle(tester);
  await tester.tap(support);
  final ticket = find.text(ticketSubject);
  await ShoppingTest.waitFor(tester, ticket);
  final sendPhoto = find.byKey(AppWidgetKeys.supportSendPhotoButton);
  if (sendPhoto.evaluate().isEmpty) {
    await ShoppingTest.reveal(tester, ticket);
    await tester.tap(ticket);
    await ShoppingTest.waitFor(tester, sendPhoto);
  }
  await ShoppingTest.reveal(tester, sendPhoto);
  await tester.tap(sendPhoto);
  final confirmPhoto = find.byKey(AppWidgetKeys.chatPhotoSendButton);
  await ShoppingTest.waitFor(tester, confirmPhoto);
  await ShoppingTest.settle(tester);
  await tester.tap(confirmPhoto);
  await ShoppingTest.waitApi(tester, () async {
    final answer = await api.get<Object?>('/support/tickets', options: customer);
    return apiPayload<Object>(answer).toString().contains('images/');
  }, 'the photo with the support request');
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'support-photo');
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: photos added to a return and a support request');

  // The shop gives a discount from three mugs on.
  await ShoppingTest.signInToApp(tester, 'seller@example.com');
  await openAccount();
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountSellerDashboardButton);
  await ShoppingTest.waitFor(tester, find.byType(ListView));
  final discount = find.byKey(AppWidgetKeys.quantityDiscountButton(mugId));
  await ShoppingTest.revealInList(tester, discount);
  await tester.tap(discount);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.quantityDiscountUnits));
  await tester.enterText(find.byKey(AppWidgetKeys.quantityDiscountUnits), '3');
  await tester.enterText(find.byKey(AppWidgetKeys.quantityDiscountPercent), '20');
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.screenshot(tester, binding, 'quantity-discount');
  await tester.tap(find.byKey(AppWidgetKeys.quantityDiscountSave));
  await ShoppingTest.waitApi(
    tester,
    () async => (await read('/seller/products/$mugId', shop))['quantity_discount'] != null,
    'the quantity discount',
  );
  final three = await read('/orders/${await buy(mugId, 3)}', customer);
  expect(three['total_satang'], 120000, reason: 'three mugs of 500 baht with 20% off');
  debugPrint('E2E: a quantity discount lowered the price of three');

  // It ships the waiting order from the list.
  Future<void> openTab(String label) async {
    final tab = find.descendant(of: find.byType(TabBar), matching: find.text(label));
    await tester.ensureVisible(tab);
    await ShoppingTest.settle(tester);
    await tester.tap(tab);
  }

  await openTab(l10n.orders);
  final shipMany = find.byKey(AppWidgetKeys.shipOrdersOpen);
  await ShoppingTest.waitFor(tester, shipMany);
  await ShoppingTest.settle(tester);
  await tester.tap(shipMany);
  final number = find.byKey(AppWidgetKeys.shipOrderNumber(waitingId));
  final check = find.byKey(AppWidgetKeys.shipOrdersCheck);
  await ShoppingTest.waitFor(tester, find.text(l10n.shipOrdersTypeHelp));
  final carrier = find.descendant(
    of: find.byType(ParcelCarrierField),
    matching: find.byType(TextField),
  );
  await ShoppingTest.reveal(tester, carrier);
  await tester.enterText(carrier, 'Kerry');
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.reveal(tester, number);
  await tester.enterText(number, 'KER-E2E-5');
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.screenshot(tester, binding, 'ship-orders');
  if (check.hitTestable().evaluate().isEmpty) await ShoppingTest.reveal(tester, check);
  await tester.tap(check);
  final confirm = find.byKey(AppWidgetKeys.shipOrdersConfirm);
  await ShoppingTest.waitFor(tester, confirm);
  await ShoppingTest.screenshot(tester, binding, 'ship-orders-checked');
  await tester.tap(confirm);
  await ShoppingTest.waitApi(
    tester,
    () async => (await read('/orders/$waitingId', customer))['status'] == 'shipped',
    'the order shipped',
  );
  await ShoppingTest.settle(tester);
  await back(shipMany);
  debugPrint('E2E: an order shipped from the list of waiting orders');

  // Last it tells its followers.
  await openTab(l10n.coupons);
  final news = find.byKey(AppWidgetKeys.shopNewsOpen);
  await ShoppingTest.waitFor(tester, news);
  await ShoppingTest.settle(tester);
  await tester.tap(news);
  final newsText = 'แก้วใบใหม่มาแล้ว $runId';
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.shopNewsText));
  await ShoppingTest.fillKey(tester, AppWidgetKeys.shopNewsText, newsText);
  await ShoppingTest.dismissKeyboard(tester);
  final send = find.byKey(AppWidgetKeys.shopNewsSend);
  await ShoppingTest.reveal(tester, send);
  await ShoppingTest.screenshot(tester, binding, 'shop-news');
  await tester.tap(send);
  await ShoppingTest.waitApi(tester, () async {
    final page = await read('/notifications', customer);
    return (page['items'] as List<dynamic>).cast<Map<String, dynamic>>().any(
      (item) => item['type'] == 'shop_news' && item['body'] == newsText,
    );
  }, 'the news with the follower');
  await ShoppingTest.settle(tester);
  await back(news);
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);

  await ShoppingTest.signInToApp(tester, email);
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navNotificationsTab);
  final notice = find.widgetWithText(NotificationTile, newsText);
  await ShoppingTest.waitFor(tester, notice);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'shop-news-notice');
  await tester.tap(notice);
  final shopPage = find.byType(SellerStorefrontScreen);
  await ShoppingTest.waitFor(tester, shopPage);
  // The news comes after the shop's vouchers, which can push it off the screen.
  await tester.scrollUntilVisible(
    find.descendant(of: shopPage, matching: find.text(newsText)),
    160,
    scrollable: find.descendant(of: shopPage, matching: find.byType(Scrollable)).first,
  );
  debugPrint('E2E: shop news reached a follower');
  expect(tester.takeException(), isNull);
}
