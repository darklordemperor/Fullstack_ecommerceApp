import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/catalog_search_field.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_banner.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// The shop asks for a low-stock alert, takes a packing slip, replies to a
/// review, closes for a holiday and answers a chat with a saved reply. The
/// customer finds its product through a suggestion, finds a review helpful,
/// buys an old order again, saves the line for later and back, is told about
/// the holiday at checkout, switches the order emails off and signs out the
/// other devices.
///
/// The orders, their delivery, the reviews and the chat's first message come
/// from the API: the shopping journey already makes those by hand.
Future<void> shopExtrasJourney(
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
  final productName = 'Extras teapot $runId';
  final product = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/products',
      data: {
        'name': productName,
        'description': 'Isolated Android journey fixture.',
        'category': 'Electronics',
        'price': 450,
        'stock': 10,
        'images': <String>[],
      },
      options: shop,
    ),
  );
  final productId = product['id'] as String;
  addTearDown(() async {
    // The seed shop is shared: leave it open whatever happened.
    await api.delete<Object?>('/seller/holiday', options: shop);
    await api.put<Object?>('/seller/quick-replies', data: {'replies': <String>[]}, options: shop);
    await api.delete<Object?>('/products/$productId', options: shop);
  });

  /// Registers a customer who bought the product, got it and reviewed it.
  Future<({Options customer, String orderId})> buyAndReview(
    String email,
    String title,
    String body,
  ) async {
    await api.post<Object?>(
      '/auth/register',
      data: {
        'name': 'Android',
        'lastname': 'Extras',
        'age': 30,
        'gender': 'Other',
        'email': email,
        'address': '1 Extras Road Bangkok',
        'password': 'abc12345',
        'confirm_password': 'abc12345',
        'accept_privacy_policy': true,
        'privacy_policy_version': privacyPolicyVersion,
      },
    );
    final customer = await signIn(email);
    final checkout = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/cart/buy-now',
        data: {'product_id': productId, 'quantity': 2},
        options: Options(headers: {...?customer.headers, 'Idempotency-Key': email}),
      ),
    );
    final orderId = (checkout['order_ids'] as List<dynamic>).single as String;
    await api.post<Object?>(
      '/payments/mock/confirm',
      data: {'reference': (checkout['payment'] as Map<String, dynamic>)['reference']},
      options: customer,
    );
    for (final step in [
      {'status': 'processing'},
      {'status': 'shipped', 'tracking_carrier': 'Kerry', 'tracking_number': 'KER-E2E-2'},
      {'status': 'delivered'},
    ]) {
      await api.put<Object?>('/seller/orders/$orderId/fulfillment', data: step, options: shop);
    }
    await api.put<Object?>(
      '/products/$productId/reviews',
      data: {'rating': 5, 'title': title, 'body': body},
      options: customer,
    );
    return (customer: customer, orderId: orderId);
  }

  const reviewTitle = 'Pours without a drop';
  const otherTitle = 'A good size for two';
  final email = 'android-extras$runId@example.com';
  final (:customer, :orderId) = await buyAndReview(
    email,
    reviewTitle,
    'Keeps the tea warm for an hour.',
  );
  await buyAndReview('android-other$runId@example.com', otherTitle, 'It fits a small table.');
  const question = 'Does the lid come off for cleaning?';
  final chat = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/conversations',
      data: {'seller_id': product['seller_id'], 'product_id': productId, 'body': question},
      options: customer,
    ),
  );
  final chatId = (chat['conversation'] as Map<String, dynamic>)['id'] as String;

  final shared = RecordingFileShare();
  await tester.pumpWidget(
    ProviderScope(
      // The share sheet is native UI the test cannot tap.
      overrides: [fileShareGatewayProvider.overrideWithValue(shared)],
      child: const ShopApp(),
    ),
  );
  await binding.convertFlutterSurfaceToImage();
  Future<void> signInToApp(String email) async {
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
    await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), email);
    await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), 'abc12345');
    await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
  }

  Future<void> back(Finder expected) async {
    await tester.tap(find.byTooltip(l10n.navigateBack).last);
    await ShoppingTest.waitFor(tester, expected);
  }

  /// Scrolls the open dashboard tab, or the cart, to [finder].
  Future<void> revealInList(Finder finder) async {
    await ShoppingTest.waitFor(tester, find.byType(ListView));
    await tester.scrollUntilVisible(
      finder,
      160,
      scrollable: find
          .descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable))
          .first,
    );
    await tester.ensureVisible(finder);
    await ShoppingTest.settle(tester);
  }

  // The shop wants to know when the teapots run low, takes the order's packing
  // slip, answers the review and closes for a week.
  await signInToApp('seller@example.com');
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountSellerDashboardButton);
  final alert = find.byKey(AppWidgetKeys.stockAlertButton(productId));
  await ShoppingTest.waitFor(tester, find.text(productName));
  await revealInList(alert);
  await tester.tap(alert);
  final threshold = find.byKey(AppWidgetKeys.stockAlertField);
  await ShoppingTest.waitFor(tester, threshold);
  await tester.enterText(threshold, '3');
  await ShoppingTest.dismissKeyboard(tester);
  await tester.tap(find.byKey(AppWidgetKeys.stockAlertSave));
  await ShoppingTest.waitApi(tester, () async {
    final alerts = apiPayload<List<dynamic>>(
      await api.get<Object?>('/seller/stock-alerts', options: shop),
    );
    return alerts.cast<Map<String, dynamic>>().any(
      (alert) => alert['product_id'] == productId && alert['threshold'] == 3,
    );
  }, 'low-stock alert at 3');
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'low-stock-alert');
  debugPrint('E2E: a low-stock alert set from the app');

  // The dashboard's total of orders has the same label.
  final ordersTab = find.descendant(of: find.byType(TabBar), matching: find.text(l10n.orders));
  await tester.ensureVisible(ordersTab);
  await ShoppingTest.settle(tester);
  await tester.tap(ordersTab);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.downloadOrders));
  final slip = find.byKey(AppWidgetKeys.packingSlip(orderId));
  await revealInList(slip);
  await ShoppingTest.screenshot(tester, binding, 'seller-order-packing-slip');
  await tester.tap(slip);
  await ShoppingTest.waitUntil(tester, () => shared.files.isNotEmpty, 'packing slip shared');
  expect(shared.files.single.name, 'packing-slip-$orderId.pdf');
  expect(String.fromCharCodes(shared.files.single.bytes.take(5)), '%PDF-');
  debugPrint('E2E: a packing slip downloaded and handed to sharing');

  final reviewsTab = find.text(l10n.sellerReviewsTab);
  await ShoppingTest.waitFor(tester, reviewsTab);
  await tester.ensureVisible(reviewsTab.first);
  await ShoppingTest.settle(tester);
  await tester.tap(reviewsTab.first);
  await ShoppingTest.waitFor(tester, find.text(reviewTitle));
  final reviews = apiPayload<List<dynamic>>(
    await api.get<Object?>('/seller/reviews', options: shop),
  );
  String reviewWith(String title) =>
      reviews.cast<Map<String, dynamic>>().singleWhere(
            (review) => review['product_id'] == productId && review['title'] == title,
          )['id']
          as String;
  final reviewId = reviewWith(reviewTitle);
  final reply = find.byKey(AppWidgetKeys.sellerReplyToReview(reviewId));
  await tester.ensureVisible(reply);
  await ShoppingTest.settle(tester);
  await tester.tap(reply);
  const replyText = 'Thank you, enjoy your tea!';
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.productTextEntryField));
  await ShoppingTest.fillKey(tester, AppWidgetKeys.productTextEntryField, replyText);
  await ShoppingTest.dismissKeyboard(tester);
  await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
  await ShoppingTest.waitFor(tester, find.text(l10n.replySaved));
  await ShoppingTest.screenshot(tester, binding, 'seller-review-reply');
  debugPrint('E2E: the shop replied to a review from the app');

  await tester.tap(find.byTooltip(l10n.editStorefront));
  final startHoliday = find.byKey(AppWidgetKeys.shopHolidayStart);
  await ShoppingTest.waitFor(tester, find.text(l10n.storefrontProfile));
  await ShoppingTest.reveal(tester, startHoliday);
  await tester.tap(startHoliday);
  // The picker opens on the day a week from now.
  final picker = find.byType(DatePickerDialog);
  await ShoppingTest.waitFor(tester, picker);
  await tester.tap(find.descendant(of: picker, matching: find.byType(TextButton)).last);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.shopHolidayMessage));
  const holidayMessage = 'Back after the festival';
  await tester.enterText(find.byKey(AppWidgetKeys.shopHolidayMessage), holidayMessage);
  await ShoppingTest.dismissKeyboard(tester);
  await tester.tap(find.byKey(AppWidgetKeys.shopHolidayConfirm));
  final endHoliday = find.byKey(AppWidgetKeys.shopHolidayEnd);
  await ShoppingTest.waitFor(tester, endHoliday);
  await ShoppingTest.reveal(tester, endHoliday);
  await ShoppingTest.screenshot(tester, binding, 'shop-holiday');
  final closed = await read('/seller/profile', shop);
  expect(closed['holiday_until'], isNotEmpty);
  expect(closed['holiday_message'], holidayMessage);
  await back(reviewsTab);
  await back(find.byType(ProfileScreen));
  debugPrint('E2E: the shop closed for a holiday from the app');

  // It saves an answer while replying to the chat, and sends it.
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountShopChatsButton);
  final chatRow = find.byKey(AppWidgetKeys.conversationTile(chatId));
  await ShoppingTest.waitFor(tester, chatRow);
  await tester.tap(chatRow);
  final quickReplies = find.byKey(AppWidgetKeys.chatQuickReplies);
  await ShoppingTest.waitFor(tester, find.text(question));
  await tester.tap(quickReplies);
  final addReply = find.byKey(AppWidgetKeys.quickReplyAdd);
  await ShoppingTest.waitFor(tester, addReply);
  await tester.tap(addReply);
  const savedReply = 'Yes, it does.';
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.productTextEntryField));
  await tester.enterText(find.byKey(AppWidgetKeys.productTextEntryField), savedReply);
  await ShoppingTest.dismissKeyboard(tester);
  await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
  final savedTile = find.widgetWithText(ListTile, savedReply);
  await ShoppingTest.waitFor(tester, savedTile);
  await ShoppingTest.screenshot(tester, binding, 'quick-replies');
  await tester.tap(savedTile);
  final composer = find.byKey(AppWidgetKeys.chatComposerField);
  await ShoppingTest.waitFor(
    tester,
    find.descendant(of: composer, matching: find.text(savedReply)),
  );
  await tester.tap(find.byKey(AppWidgetKeys.chatSendButton));
  await ShoppingTest.waitForSent(tester, AppWidgetKeys.chatComposerField, savedReply);
  await ShoppingTest.dismissKeyboard(tester);
  await back(chatRow);
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: a saved quick reply answered the chat');

  // The customer types part of the name and opens the suggested product.
  await signInToApp(email);
  final search = find.byKey(AppWidgetKeys.catalogSearchField);
  await ShoppingTest.waitFor(tester, search);
  await tester.enterText(search, productName.substring(0, productName.length - 2));
  final suggestion = find.widgetWithText(SearchOptionTile, productName);
  await ShoppingTest.waitFor(tester, suggestion);
  await ShoppingTest.screenshot(tester, binding, 'search-suggestions');
  await tester.tap(suggestion);
  await ShoppingTest.waitFor(tester, find.byType(ShopHolidayBanner));
  await ShoppingTest.reveal(tester, find.text(holidayMessage));
  // The newer review comes first on the page.
  final otherId = reviewWith(otherTitle);
  final helpful = find.byKey(AppWidgetKeys.reviewHelpful(otherId));
  await ShoppingTest.reveal(tester, helpful);
  await tester.tap(helpful);
  await ShoppingTest.waitApi(tester, () async {
    final votes = apiPayload<List<dynamic>>(
      await api.get<Object?>('/products/$productId/reviews/helpful', options: customer),
    );
    return votes.contains(otherId);
  }, 'helpful vote');
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'review-helpful');
  debugPrint('E2E: a review voted helpful');
  await ShoppingTest.reveal(tester, find.text(replyText));
  await ShoppingTest.screenshot(tester, binding, 'review-with-reply');
  await back(find.byKey(AppWidgetKeys.homeScreen));
  debugPrint('E2E: a search suggestion opened the product with the reply and the holiday');

  // Buying the delivered order again fills the cart; the closed shop only
  // stops the checkout.
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountOrdersButton);
  await ShoppingTest.openOrder(tester, '#${orderId.substring(orderId.length - 8)}');
  final buyAgain = find.byKey(AppWidgetKeys.orderBuyAgainButton);
  await ShoppingTest.reveal(tester, buyAgain);
  await tester.tap(buyAgain);
  final line = find.byKey(AppWidgetKeys.cartLineCheckbox('$productId:'));
  await ShoppingTest.waitFor(tester, line);
  final cart = (await read('/cart', customer))['items'] as List<dynamic>;
  expect((cart.single as Map<String, dynamic>)['quantity'], 2);
  await ShoppingTest.screenshot(tester, binding, 'buy-again-cart');
  final lineId = '$productId:';
  final saveForLater = find.byKey(AppWidgetKeys.saveForLater(lineId));
  await revealInList(saveForLater);
  await tester.tap(saveForLater);
  final moveToCart = find.byKey(AppWidgetKeys.moveToCart(lineId));
  await ShoppingTest.waitFor(tester, moveToCart);
  final emptied = await read('/cart', customer);
  expect(emptied['items'], isEmpty);
  expect(emptied['saved_items'], hasLength(1));
  await revealInList(moveToCart);
  await ShoppingTest.screenshot(tester, binding, 'saved-for-later');
  await tester.tap(moveToCart);
  await ShoppingTest.waitFor(tester, line);
  debugPrint('E2E: a cart line saved for later and moved back');
  if (tester.widget<Checkbox>(line).value != true) {
    await tester.tap(line);
    await ShoppingTest.settle(tester);
  }
  await tester.tap(find.byKey(AppWidgetKeys.cartCheckoutButton));
  await ShoppingTest.waitFor(tester, find.text(l10n.shopHolidayCheckoutHelp));
  final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
  expect(tester.widget<FilledButton>(placeOrder).onPressed, isNull);
  await ShoppingTest.screenshot(tester, binding, 'checkout-shop-on-holiday');
  await back(line);
  debugPrint('E2E: buy again filled the cart and checkout waits for the shop to return');

  // Order emails are on until the customer switches them off.
  expect((await read('/users/me/notification-preferences', customer))['order_emails'], isTrue);
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navNotificationsTab);
  final openSettings = find.byKey(AppWidgetKeys.notificationsPushSettingsButton);
  await ShoppingTest.waitFor(tester, openSettings);
  await tester.tap(openSettings);
  final emails = find.byKey(AppWidgetKeys.orderEmailsSwitch);
  await ShoppingTest.waitFor(tester, emails);
  await tester.ensureVisible(emails);
  await ShoppingTest.settle(tester);
  await tester.tap(emails);
  await ShoppingTest.waitApi(
    tester,
    () async =>
        (await read('/users/me/notification-preferences', customer))['order_emails'] == false,
    'order emails switched off',
  );
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'order-emails-off');
  debugPrint('E2E: order emails switched off in the app');

  // Last: signing out the other devices ends the test's own API session.
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.profileDevicesButton);
  await ShoppingTest.waitFor(tester, find.text(l10n.deviceThisOne));
  final devices = apiPayload<List<dynamic>>(
    await api.get<Object?>('/users/me/sessions', options: customer),
  ).cast<Map<String, dynamic>>();
  expect(devices, hasLength(2));
  final phone = devices.singleWhere((device) => device['current'] == false)['device'] as String;
  expect(phone, isNotEmpty, reason: 'the app names the phone it runs on');
  expect(find.text(phone), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'signed-in-devices');
  final signOutOthers = find.byKey(AppWidgetKeys.devicesSignOutOthers);
  await ShoppingTest.reveal(tester, signOutOthers);
  await tester.tap(signOutOthers);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.deviceSignOutConfirm));
  await tester.tap(find.byKey(AppWidgetKeys.deviceSignOutConfirm));
  await ShoppingTest.waitUntil(
    tester,
    () => signOutOthers.evaluate().isEmpty,
    'the other device to leave the list',
  );
  final refused = await api.get<Object?>(
    '/users/me',
    options: customer.copyWith(validateStatus: (_) => true),
  );
  expect(refused.statusCode, 401);
  debugPrint('E2E: "$phone" signed the other device out, whose token is refused');
  expect(tester.takeException(), isNull);
}
