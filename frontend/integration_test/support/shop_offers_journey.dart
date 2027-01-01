import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_detail_controls.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_image_gallery.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// The shop plans when a product goes on sale, then shows it right away. A
/// customer finds a product with a misspelled Thai search, sees the chosen
/// variant's own photo, saves the shop's voucher, uses the one checkout
/// suggests, leaves the shop a note and is reminded to review after the
/// delivery. Last the account moves to another email address.
///
/// The product, its photos, the voucher and the delivery come from the API.
Future<void> shopOffersJourney(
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
  Future<int?> publicStatus(String productId) async => (await api.get<Object?>(
    '/products/$productId',
    // The API keeps a public answer for 5 seconds per address.
    queryParameters: {'read': DateTime.now().microsecondsSinceEpoch},
    options: Options(validateStatus: (_) => true),
  )).statusCode;

  final shop = await signIn('seller@example.com');
  Future<String> photo(ui.Color color) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(color, .src);
    final image = await recorder.endRecording().toImage(320, 320);
    final png = (await image.toByteData(format: .png))!;
    final uploaded = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/seller/images',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            Uint8List.sublistView(png),
            filename: 'photo.png',
            contentType: DioMediaType('image', 'png'),
          ),
        }),
        options: shop,
      ),
    );
    return uploaded['url'] as String;
  }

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

  final red = await photo(const ui.Color(0xFFC62828));
  final blue = await photo(const ui.Color(0xFF1565C0));
  final cupName = 'แก้วกาแฟเซรามิก $runId';
  Map<String, Object?> variant(String name, String image) => {
    'sku': '$name-$runId',
    'name': name,
    'options': {'color': name},
    'price': 500,
    'stock': 5,
    'image': image,
  };
  final cup = await addProduct({
    'name': cupName,
    'images': [red, blue],
    'variants': [variant('Red', red), variant('Blue', blue)],
  });
  final plannedName = 'Planned teapot $runId';
  final plannedId = (await addProduct({'name': plannedName}))['id'] as String;
  final voucherCode = 'CUP${runId.substring(runId.length - 8)}';
  final voucher = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/seller/coupons',
      data: {
        'code': voucherCode,
        'description': 'All cups',
        'discount_type': 'percent',
        'discount_value': 20,
        'status': 'active',
        'visibility': 'public',
        'per_user_limit': 1,
        'starts_at': DateTime.now().toUtc().subtract(const Duration(hours: 1)).toIso8601String(),
        'ends_at': DateTime.now().toUtc().add(const Duration(days: 2)).toIso8601String(),
      },
      options: shop,
    ),
  );
  addTearDown(
    () => api.patch<Object?>(
      '/seller/coupons/${voucher['id']}/status',
      data: {'status': 'paused'},
      options: shop,
    ),
  );

  final email = 'android-offers$runId@example.com';
  await api.post<Object?>(
    '/auth/register',
    data: {
      'name': 'Android',
      'lastname': 'Offers',
      'age': 30,
      'gender': 'Other',
      'email': email,
      'address': '1 Offers Road Bangkok',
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
      'recipient_name': 'Android Offers',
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

  // The shop hides a product and plans when it comes back: the 15th of next
  // month, so that the time chosen is never in the past.
  await ShoppingTest.signInToApp(tester, 'seller@example.com');
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountSellerDashboardButton);
  final hide = find.byKey(AppWidgetKeys.hideProductButton(plannedId));
  await ShoppingTest.waitFor(tester, find.byType(ListView));
  await ShoppingTest.revealInList(tester, hide);
  await tester.tap(hide);
  final schedule = find.byKey(AppWidgetKeys.scheduleProductButton(plannedId));
  await ShoppingTest.waitFor(tester, schedule);
  await ShoppingTest.revealInList(tester, schedule);
  await tester.tap(schedule);
  final day = find.byType(DatePickerDialog);
  await ShoppingTest.waitFor(tester, day);
  final material = MaterialLocalizations.of(tester.element(day));
  await tester.tap(find.byTooltip(material.nextMonthTooltip));
  await ShoppingTest.settle(tester);
  await tester.tap(find.descendant(of: day, matching: find.text('15')));
  await ShoppingTest.settle(tester);
  await tester.tap(find.descendant(of: day, matching: find.text(material.okButtonLabel)));
  final time = find.byType(TimePickerDialog);
  await ShoppingTest.waitFor(tester, time);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'product-start-time');
  await tester.tap(find.descendant(of: time, matching: find.text(material.okButtonLabel)));
  await ShoppingTest.waitApi(
    tester,
    () async => (await read('/seller/products/$plannedId', shop))['publish_at'] != null,
    'the product planned',
  );
  expect(await publicStatus(plannedId), 404);
  await ShoppingTest.settle(tester);
  await ShoppingTest.revealInList(tester, hide);
  await ShoppingTest.screenshot(tester, binding, 'product-planned');
  // The message about the plan lies over the button for a moment.
  await ShoppingTest.waitUntil(
    tester,
    () => find.byType(SnackBar).evaluate().isEmpty,
    'the message about the plan to go',
  );
  await tester.tap(hide);
  await ShoppingTest.waitApi(
    tester,
    () async => await publicStatus(plannedId) == 200,
    'the product on sale right away',
  );
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: a product planned for later and shown right away');

  // A tone mark is missing in the search; the catalog's names correct it.
  await ShoppingTest.signInToApp(tester, email);
  final search = find.byKey(AppWidgetKeys.catalogSearchField);
  await ShoppingTest.waitFor(tester, search);
  const misspelled = 'แกวกาแฟเซรามิก';
  await tester.enterText(search, misspelled);
  await ShoppingTest.dismissKeyboard(tester);
  // What the keyboard's search key does; the test cannot press that one.
  tester.widget<TextField>(search).onSubmitted!(misspelled);
  final corrected = find.byType(SearchCorrectionNote);
  await ShoppingTest.waitFor(tester, corrected);
  expect(
    find.descendant(of: corrected, matching: find.textContaining('แก้วกาแฟเซรามิก')),
    findsOneWidget,
  );
  final result = find.text(cupName);
  await ShoppingTest.reveal(tester, result);
  await ShoppingTest.screenshot(tester, binding, 'thai-search-corrected');
  await tester.tap(result);
  debugPrint('E2E: a misspelled Thai search found the product');

  // Choosing the blue one shows its photo.
  final blueChoice = find.widgetWithText(ChoiceChip, 'Blue • ฿500.00');
  await ShoppingTest.waitFor(tester, find.byType(ProductImageGallery));
  await ShoppingTest.reveal(tester, blueChoice);
  await tester.tap(blueChoice);
  await ShoppingTest.settle(tester);
  final gallery = find.byType(ProductImageGallery);
  await tester.scrollUntilVisible(gallery, -160, scrollable: find.byType(Scrollable).first);
  await ShoppingTest.settle(tester);
  final shown = find.descendant(
    of: gallery,
    matching: find.byWidgetPredicate((widget) => widget is AppProductImage && widget.image == blue),
  );
  expect(shown.hitTestable(), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'variant-photo');
  debugPrint('E2E: the chosen variant shows its own photo');

  // The shop's voucher goes into the wallet.
  final shopLink = find.widgetWithText(ProductMetaChip, cup['seller_name'] as String);
  await ShoppingTest.reveal(tester, shopLink);
  await tester.tap(shopLink);
  final save = find.byKey(AppWidgetKeys.saveVoucher(voucher['id'] as String));
  final shopPage = find.byType(SellerProfileHeader);
  await ShoppingTest.waitFor(tester, shopPage);
  await tester.scrollUntilVisible(
    save,
    160,
    scrollable: find.ancestor(of: shopPage, matching: find.byType(Scrollable)).first,
  );
  await tester.ensureVisible(save);
  await ShoppingTest.settle(tester);
  await tester.tap(save);
  await ShoppingTest.waitApi(tester, () async {
    final wallet = apiPayload<List<dynamic>>(
      await api.get<Object?>('/users/me/vouchers', options: customer),
    );
    return wallet.length == 1;
  }, 'the voucher saved');
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'voucher-saved');
  await back(shopLink);
  final add = find.byKey(AppWidgetKeys.productAddToCartButton);
  await ShoppingTest.reveal(tester, add);
  await tester.tap(add);
  await ShoppingTest.waitFor(tester, find.text(l10n.addedToCart));
  await back(find.byKey(AppWidgetKeys.homeScreen));
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountVouchersButton);
  final inWallet = find.byKey(AppWidgetKeys.walletVoucher(voucherCode));
  await ShoppingTest.waitFor(tester, inWallet);
  await ShoppingTest.screenshot(tester, binding, 'voucher-wallet');
  await back(find.byType(ProfileScreen));
  debugPrint('E2E: a voucher saved on the shop page waits in the wallet');

  // Checkout suggests it, and the shop gets a note with the order.
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navCartTab);
  final blueId = ((cup['variants'] as List<dynamic>).last as Map<String, dynamic>)['id'] as String;
  final line = find.byKey(AppWidgetKeys.cartLineCheckbox('${cup['id']}:$blueId'));
  await ShoppingTest.waitFor(tester, line);
  if (tester.widget<Checkbox>(line).value != true) {
    await tester.tap(line);
    await ShoppingTest.settle(tester);
  }
  final toCheckout = find.byKey(AppWidgetKeys.cartCheckoutButton);
  await ShoppingTest.waitUntil(
    tester,
    () => tester.widget<ButtonStyleButton>(toCheckout).onPressed != null,
    'the cart line to be read',
  );
  await tester.tap(toCheckout);
  final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
  await ShoppingTest.waitFor(tester, placeOrder);
  final noteField = AppWidgetKeys.checkoutNote(cup['seller_id'] as String);
  const note = 'กรุณาห่อของขวัญ';
  await ShoppingTest.fillKey(tester, noteField, note);
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.screenshot(tester, binding, 'checkout-note');
  final voucherButton = find.byKey(AppWidgetKeys.checkoutUseVoucher);
  await ShoppingTest.reveal(tester, voucherButton);
  await ShoppingTest.screenshot(tester, binding, 'checkout-voucher-suggested');
  await tester.tap(voucherButton);
  await ShoppingTest.waitUntil(
    tester,
    () => voucherButton.evaluate().isEmpty,
    'the suggested voucher applied',
  );
  await ShoppingTest.waitUntil(
    tester,
    () => tester.widget<FilledButton>(placeOrder).onPressed != null,
    'the shipping quote',
  );
  await tester.tap(placeOrder);
  await ShoppingTest.waitFor(tester, find.text(l10n.orderDetails));
  final order =
      apiPayload<List<dynamic>>(await api.get<Object?>('/orders', options: customer)).single
          as Map<String, dynamic>;
  final orderId = order['id'] as String;
  expect(order['payment_status'], 'paid');
  expect(order['customer_note'], note);
  expect(order['discount_satang'], 10000);
  await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
  await ShoppingTest.reveal(tester, find.textContaining(note));
  await ShoppingTest.screenshot(tester, binding, 'order-with-note');
  debugPrint('E2E: the suggested voucher and a note went with the order');

  // Once it is delivered, one reminder asks for a review.
  for (final step in [
    {'status': 'processing'},
    {'status': 'shipped', 'tracking_carrier': 'Kerry', 'tracking_number': 'KER-E2E-3'},
    {'status': 'delivered'},
  ]) {
    await api.put<Object?>('/seller/orders/$orderId/fulfillment', data: step, options: shop);
  }
  await ShoppingTest.waitApi(tester, () async {
    final page = await read('/notifications', customer);
    return (page['items'] as List<dynamic>).cast<Map<String, dynamic>>().any(
      (item) => item['type'] == 'review_reminder',
    );
  }, 'the review reminder');
  // The order opened over the list of orders, and that over the home tab.
  await back(find.byType(OrdersScreen));
  await back(find.byKey(AppWidgetKeys.navNotificationsTab));
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navNotificationsTab);
  final reminder = find.widgetWithText(NotificationTile, l10n.reviewReminderNoticeTitle);
  await ShoppingTest.waitFor(tester, reminder);
  await ShoppingTest.screenshot(tester, binding, 'review-reminder');
  debugPrint('E2E: a reminder to review the delivered order');

  // The account moves to another address with the code mailed there.
  final newEmail = 'android-moved$runId@example.com';
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.profileChangeEmailButton);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.changeEmailNewField));
  await ShoppingTest.fillKey(tester, AppWidgetKeys.changeEmailNewField, newEmail);
  await ShoppingTest.fillKey(tester, AppWidgetKeys.changeEmailPasswordField, 'abc12345');
  await ShoppingTest.dismissKeyboard(tester);
  final send = find.byKey(AppWidgetKeys.changeEmailSendButton);
  await ShoppingTest.reveal(tester, send);
  await tester.tap(send);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.changeEmailCodeField));
  final code = await ShoppingTest.mailedCode(tester, newEmail, 'Confirm your new email');
  await ShoppingTest.fillKey(tester, AppWidgetKeys.changeEmailCodeField, code);
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.screenshot(tester, binding, 'change-email-code');
  final confirm = find.byKey(AppWidgetKeys.changeEmailConfirmButton);
  await ShoppingTest.reveal(tester, confirm);
  await tester.tap(confirm);
  await ShoppingTest.waitUntil(tester, () => confirm.evaluate().isEmpty, 'the address changed');
  expect((await read('/users/me', await signIn(newEmail)))['email'], newEmail);
  debugPrint('E2E: the account moved to another email address');
  expect(tester.takeException(), isNull);
}
