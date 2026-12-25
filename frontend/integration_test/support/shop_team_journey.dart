import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/media/media_url.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// The shop invites a customer to help with its products. The customer is told
/// about the new sign-in, finds a product in a category an admin added, filters
/// its reviews and the own orders, sends a photo in a chat, reads on without a
/// connection, joins the shop, hides a product and shows it again. The owner
/// finds that in the activity log and removes the person.
///
/// The orders, the reviews, the category and the confirmed email address come
/// from the API: other journeys or tests already make those by hand.
Future<void> shopTeamJourney(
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
  Future<List<Map<String, dynamic>>> readList(String path, Options as) async =>
      apiPayload<List<dynamic>>(await api.get<Object?>(path, options: as)).cast();
  Future<int?> publicStatus(String productId) async => (await api.get<Object?>(
    '/products/$productId',
    // The API keeps a public answer for 5 seconds per address.
    queryParameters: {'read': DateTime.now().microsecondsSinceEpoch},
    options: Options(validateStatus: (_) => true),
  )).statusCode;

  // An admin adds a category with a name in both languages.
  final admin = await signIn('admin@example.com');
  const categoryNames = (en: 'Teaware', th: 'ชุดน้ำชา');
  final categoryName = l10n.localeName == 'th' ? categoryNames.th : categoryNames.en;
  Future<Map<String, dynamic>> saveCategories(
    List<Object?> Function(List<Map<String, dynamic>> items) change,
  ) async {
    final now = await read('/categories', admin);
    final items = (now['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    return apiPayload<Map<String, dynamic>>(
      await api.put<Object?>(
        '/admin/categories',
        data: {'version': now['version'], 'items': change(items)},
        options: admin,
      ),
    );
  }

  final categories = await saveCategories(
    (items) => [
      ...items,
      {'code': '', 'name_en': categoryNames.en, 'name_th': categoryNames.th},
    ],
  );
  final categoryCode =
      (categories['items'] as List<dynamic>).cast<Map<String, dynamic>>().singleWhere(
            (item) => item['name_en'] == categoryNames.en,
          )['code']
          as String;
  addTearDown(
    () => saveCategories(
      (items) => [
        for (final item in items)
          if (item['code'] != categoryCode) item,
      ],
    ),
  );

  final shop = await signIn('seller@example.com');
  Future<Map<String, dynamic>> addProduct(String name) async {
    final product = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/products',
        data: {
          'name': name,
          'description': 'Isolated Android journey fixture.',
          'category': categoryCode,
          'price': 320,
          'stock': 10,
          'images': <String>[],
        },
        options: shop,
      ),
    );
    addTearDown(() => api.delete<Object?>('/products/${product['id']}', options: shop));
    return product;
  }

  final potName = 'Team teapot $runId';
  final cupName = 'Team cup $runId';
  final pot = await addProduct(potName);
  final potId = pot['id'] as String;
  final cupId = (await addProduct(cupName))['id'] as String;
  addTearDown(() async {
    for (final person in await readList('/seller/staff', shop)) {
      await api.delete<Object?>('/seller/staff/${person['id']}', options: shop);
    }
  });

  Future<Options> register(String email) async {
    await api.post<Object?>(
      '/auth/register',
      data: {
        'name': 'Android',
        'lastname': 'Team',
        'age': 30,
        'gender': 'Other',
        'email': email,
        'address': '1 Team Road Bangkok',
        'password': 'abc12345',
        'confirm_password': 'abc12345',
        'accept_privacy_policy': true,
        'privacy_policy_version': privacyPolicyVersion,
      },
    );
    return signIn(email);
  }

  Future<String> buy(Options customer, String productId, {required bool delivered}) async {
    final checkout = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/cart/buy-now',
        data: {'product_id': productId, 'quantity': 1},
        options: Options(
          headers: {
            ...?customer.headers,
            'Idempotency-Key': 'team-$productId-${DateTime.now().microsecondsSinceEpoch}',
          },
        ),
      ),
    );
    await api.post<Object?>(
      '/payments/mock/confirm',
      data: {'reference': (checkout['payment'] as Map<String, dynamic>)['reference']},
      options: customer,
    );
    final orderId = (checkout['order_ids'] as List<dynamic>).single as String;
    for (final step in [
      if (delivered) ...[
        {'status': 'processing'},
        {'status': 'shipped', 'tracking_carrier': 'Kerry', 'tracking_number': 'KER-E2E-3'},
        {'status': 'delivered'},
      ],
    ]) {
      await api.put<Object?>('/seller/orders/$orderId/fulfillment', data: step, options: shop);
    }
    return orderId;
  }

  Future<void> review(
    Options customer, {
    required int rating,
    required String title,
    List<String> photos = const [],
  }) => api.put<Object?>(
    '/products/$potId/reviews',
    data: {'rating': rating, 'title': title, 'body': 'A fixture review.', 'photos': photos},
    options: customer,
  );

  final photo = await ShoppingTest.devicePhoto();
  final previousPicker = ImagePickerPlatform.instance;
  ImagePickerPlatform.instance = DevicePhotoPicker(photo.path);
  addTearDown(() => ImagePickerPlatform.instance = previousPicker);

  final email = 'android-team$runId@example.com';
  final customer = await register(email);
  await api.post<Object?>('/users/me/email/verification', options: customer);
  await api.post<Object?>(
    '/users/me/email/verify',
    data: {'code': await ShoppingTest.mailedCode(tester, email, 'Verify your email')},
    options: customer,
  );
  final deliveredId = await buy(customer, potId, delivered: true);
  final paidId = await buy(customer, cupId, delivered: false);
  const pictured = 'Looks as in the photo';
  const plain = 'Fine, but small';
  final uploaded = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/products/$potId/reviews/photos',
      data: FormData.fromMap({
        'file': await MultipartFile.fromFile(
          photo.path,
          filename: 'review.png',
          contentType: DioMediaType('image', 'png'),
        ),
      }),
      options: customer,
    ),
  );
  await review(customer, rating: 5, title: pictured, photos: [uploaded['url'] as String]);
  final other = await register('android-team-other$runId@example.com');
  await buy(other, potId, delivered: true);
  await review(other, rating: 3, title: plain);
  final chat = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/conversations',
      data: {'seller_id': pot['seller_id'], 'product_id': potId, 'body': 'Is this a scratch?'},
      options: customer,
    ),
  );
  final chatId = (chat['conversation'] as Map<String, dynamic>)['id'] as String;

  await tester.pumpWidget(const ProviderScope(child: ShopApp()));
  await binding.convertFlutterSurfaceToImage();
  Future<void> back(Finder expected) => ShoppingTest.back(tester, l10n.navigateBack, expected);
  Future<void> openAccountRow(Key row) async {
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    await ShoppingTest.tapProfileRow(tester, row);
  }

  // The owner invites the customer to look after the products.
  await ShoppingTest.signInToApp(tester, 'seller@example.com');
  await openAccountRow(AppWidgetKeys.accountSellerDashboardButton);
  final openStaff = find.byTooltip(l10n.staffTitle);
  await ShoppingTest.waitFor(tester, openStaff);
  await tester.tap(openStaff);
  final invite = find.widgetWithText(FilledButton, l10n.staffInvite);
  await ShoppingTest.waitFor(tester, invite);
  await tester.tap(invite);
  final dialog = find.byType(AlertDialog);
  await ShoppingTest.waitFor(tester, dialog);
  await tester.enterText(find.descendant(of: dialog, matching: find.byType(TextField)), email);
  await ShoppingTest.dismissKeyboard(tester);
  final products = find.widgetWithText(CheckboxListTile, l10n.staffPermissionProducts);
  await tester.ensureVisible(products);
  await ShoppingTest.settle(tester);
  await tester.tap(products);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'staff-invite');
  await tester.tap(find.widgetWithText(FilledButton, l10n.staffSendInvitation));
  await ShoppingTest.waitFor(tester, find.textContaining(l10n.staffWaiting));
  final invited = (await readList('/seller/staff', shop)).single;
  expect(invited['email'], email);
  expect(invited['permissions'], ['products']);
  await ShoppingTest.screenshot(tester, binding, 'staff-invited');
  await back(openStaff);
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: the owner invited a person to look after the products');

  // The customer's first sign-in on this phone is news to the account, in the
  // app and in the confirmed mailbox.
  await ShoppingTest.signInToApp(tester, email);
  final phone =
      (await readList('/users/me/sessions', customer)).firstWhere(
            (device) => device['current'] == false && '${device['device']}'.contains('sdk'),
          )['device']
          as String;
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navNotificationsTab);
  final notice = find.text(l10n.newSignInBody(phone));
  await ShoppingTest.waitFor(tester, notice);
  await ShoppingTest.reveal(tester, notice);
  await ShoppingTest.screenshot(tester, binding, 'new-sign-in-notice');
  await tester.tap(notice);
  await ShoppingTest.waitFor(tester, find.text(l10n.deviceThisOne));
  await back(notice);
  await ShoppingTest.waitForMail(tester, email, 'New sign-in to your account');
  debugPrint('E2E: the sign-in on "$phone" was announced in the app and by email');

  // The admin's category is offered by its name in the app's language.
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navHomeTab);
  await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
  final category = find.widgetWithText(ChoiceChip, categoryName);
  // Chips that scroll out are dropped, so the row is found by any chip.
  await tester.scrollUntilVisible(
    category,
    120,
    scrollable: find
        .ancestor(of: find.byType(ChoiceChip).first, matching: find.byType(Scrollable))
        .first,
  );
  await ShoppingTest.settle(tester);
  await tester.tap(category);
  await ShoppingTest.settle(tester);
  final card = find.byKey(AppWidgetKeys.productCard(potId));
  await ShoppingTest.reveal(tester, card);
  expect(find.descendant(of: card, matching: find.text(categoryName)), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'admin-category');
  debugPrint('E2E: the catalog shows the category an admin added');

  // Its reviews can be narrowed to a number of stars, or to photos.
  await tester.tap(card);
  final addToCart = find.byKey(AppWidgetKeys.productAddToCartButton);
  await ShoppingTest.waitFor(tester, addToCart);
  Future<void> choose(Finder chip, {required String shown, required String gone}) async {
    await ShoppingTest.reveal(tester, chip);
    await tester.tap(chip);
    await ShoppingTest.waitUntil(
      tester,
      () => find.text(gone).evaluate().isEmpty && find.text(shown).evaluate().isNotEmpty,
      'only the review "$shown"',
    );
  }

  final threeStars = find.byKey(AppWidgetKeys.reviewStars(3));
  await choose(threeStars, shown: plain, gone: pictured);
  await ShoppingTest.reveal(tester, find.text(plain));
  await ShoppingTest.screenshot(tester, binding, 'reviews-three-stars');
  await tester.ensureVisible(threeStars);
  await ShoppingTest.settle(tester);
  await tester.tap(threeStars);
  await ShoppingTest.waitFor(tester, find.text(pictured));
  await choose(find.byKey(AppWidgetKeys.reviewPhotosOnly), shown: pictured, gone: plain);
  await ShoppingTest.screenshot(tester, binding, 'reviews-with-photos');
  await back(find.byKey(AppWidgetKeys.homeScreen));
  debugPrint('E2E: reviews filtered by stars and by photos');

  // Both orders, then one by its product, then none for the wrong status.
  await openAccountRow(AppWidgetKeys.accountOrdersButton);
  String shortNumber(String id) => '#${id.substring(id.length - 8)}';
  Finder order(String id) => find.text(shortNumber(id));
  await ShoppingTest.waitFor(tester, order(paidId));
  await ShoppingTest.reveal(tester, order(deliveredId));
  final search = find.byKey(AppWidgetKeys.orderSearch);
  await tester.scrollUntilVisible(search, -160, scrollable: find.byType(Scrollable).first);
  await tester.enterText(search, 'team cup');
  await ShoppingTest.dismissKeyboard(tester);
  await ShoppingTest.waitUntil(
    tester,
    () => order(deliveredId).evaluate().isEmpty && order(paidId).evaluate().isNotEmpty,
    'only the order with the cup',
  );
  await ShoppingTest.screenshot(tester, binding, 'orders-search');
  final deliveredChip = find.byKey(AppWidgetKeys.orderGroup('delivered'));
  await tester.ensureVisible(deliveredChip);
  await ShoppingTest.settle(tester);
  await tester.tap(deliveredChip);
  final showAll = find.text(l10n.ordersShowAll);
  await ShoppingTest.waitFor(tester, find.text(l10n.ordersNoMatch));
  await ShoppingTest.screenshot(tester, binding, 'orders-no-match');
  await tester.ensureVisible(showAll);
  await ShoppingTest.settle(tester);
  await tester.tap(showAll);
  await ShoppingTest.waitFor(tester, order(paidId));
  // Read once, the delivered order can be opened again without a connection.
  await ShoppingTest.openOrder(tester, shortNumber(deliveredId));
  await back(search);
  debugPrint('E2E: my orders searched and filtered');

  // A photo goes to the shop.
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountChatsButton);
  final chatRow = find.byKey(AppWidgetKeys.conversationTile(chatId));
  await ShoppingTest.waitFor(tester, chatRow);
  await tester.tap(chatRow);
  final addPhoto = find.byKey(AppWidgetKeys.chatPhotoButton);
  await ShoppingTest.waitFor(tester, find.text('Is this a scratch?'));
  await tester.tap(addPhoto);
  final sendPhoto = find.byKey(AppWidgetKeys.chatPhotoSendButton);
  await ShoppingTest.waitFor(tester, sendPhoto);
  await ShoppingTest.screenshot(tester, binding, 'chat-photo-preview');
  await tester.tap(sendPhoto);
  final thumbnail = find.byKey(AppWidgetKeys.chatPhotoThumbnail);
  await ShoppingTest.waitUntil(
    tester,
    () => tester
        .widgetList<RawImage>(find.descendant(of: thumbnail, matching: find.byType(RawImage)))
        .any((image) => image.image != null),
    'the sent photo to be drawn',
  );
  final messages = (await read('/conversations/$chatId/messages', shop))['items'];
  final sent = (messages as List<dynamic>).cast<Map<String, dynamic>>().singleWhere(
    (message) => message['photo'] != null,
  );
  final served = await api.get<List<int>>(
    resolveMediaUrl(
      (sent['photo'] as Map<String, dynamic>)['url'] as String,
      apiBaseUrl: api.options.baseUrl,
    ),
    options: Options(responseType: .bytes),
  );
  expect(served.headers.value('content-type'), startsWith('image/'));
  await ShoppingTest.screenshot(tester, binding, 'chat-photo');
  await tester.tap(thumbnail);
  final closeViewer = find.byKey(AppWidgetKeys.reviewPhotoViewerClose);
  await ShoppingTest.waitFor(tester, closeViewer);
  await tester.tap(closeViewer);
  await ShoppingTest.waitUntil(tester, () => closeViewer.evaluate().isEmpty, 'the photo to close');
  await back(chatRow);
  await back(find.byType(ProfileScreen));
  debugPrint('E2E: a photo sent in the chat, which the shop can open');

  // In airplane mode the pages read before still open, and nothing can be
  // bought until the connection is back.
  // Runs before the other clean-up, which needs the API, if a step fails.
  addTearDown(() => ShoppingTest.connection(on: true));
  await ShoppingTest.connection(on: false);
  final banner = find.byKey(AppWidgetKeys.offlineBanner);
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountOrdersButton);
  await ShoppingTest.openOrder(tester, shortNumber(deliveredId));
  await ShoppingTest.waitFor(tester, banner);
  final again = find.byKey(AppWidgetKeys.orderBuyAgainButton);
  await ShoppingTest.reveal(tester, find.byKey(AppWidgetKeys.orderLine(deliveredId, 0)));
  expect(find.textContaining(potName), findsWidgets);
  await ShoppingTest.reveal(tester, again);
  expect(tester.widget<FilledButton>(again).onPressed, isNull);
  await ShoppingTest.screenshot(tester, binding, 'offline-order');
  await back(order(deliveredId));
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navHomeTab);
  await ShoppingTest.reveal(tester, card);
  // The product may be among the recommendations as well by now.
  await tester.tap(card.first);
  await ShoppingTest.waitFor(tester, addToCart);
  expect(tester.widget<OutlinedButton>(addToCart).onPressed, isNull);
  await ShoppingTest.screenshot(tester, binding, 'offline-product');
  await ShoppingTest.connection(on: true);
  final check = find.byKey(AppWidgetKeys.offlineCheckButton);
  // The app also checks by itself every ten seconds.
  if (check.evaluate().isNotEmpty) await tester.tap(check);
  await ShoppingTest.waitUntil(
    tester,
    () => banner.evaluate().isEmpty,
    'the app to be back online',
  );
  expect(tester.widget<OutlinedButton>(addToCart).onPressed, isNotNull);
  await back(find.byKey(AppWidgetKeys.homeScreen));
  debugPrint('E2E: orders and products read in airplane mode, buying waited for the connection');

  // The customer joins the shop and can only reach its products.
  await openAccountRow(AppWidgetKeys.accountShopWorkButton);
  final accept = find.widgetWithText(FilledButton, l10n.shopWorkAccept);
  await ShoppingTest.waitFor(tester, accept);
  await ShoppingTest.screenshot(tester, binding, 'staff-invitation');
  await tester.tap(accept);
  await ShoppingTest.waitFor(tester, find.text(l10n.shopWorkLeave));
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountSellerDashboardButton);
  final hide = find.byKey(AppWidgetKeys.hideProductButton(potId));
  await ShoppingTest.waitFor(tester, find.text(potName));
  expect(find.descendant(of: find.byType(TabBar), matching: find.text(l10n.orders)), findsNothing);
  await ShoppingTest.revealInList(tester, hide);
  await tester.tap(hide);
  await ShoppingTest.waitApi(
    tester,
    () async => await publicStatus(potId) == 404,
    'the product hidden from shoppers',
  );
  await ShoppingTest.waitFor(tester, find.text(l10n.productHiddenLabel));
  await ShoppingTest.revealInList(tester, hide);
  await ShoppingTest.screenshot(tester, binding, 'staff-hid-product');
  await tester.tap(hide);
  await ShoppingTest.waitApi(
    tester,
    () async => await publicStatus(potId) == 200,
    'the product back in the shop',
  );
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: a staff member hid a product and showed it again');

  // The owner sees both in the log, then ends the access.
  await ShoppingTest.signInToApp(tester, 'seller@example.com');
  await openAccountRow(AppWidgetKeys.accountSellerDashboardButton);
  await ShoppingTest.waitFor(tester, openStaff);
  await tester.tap(openStaff);
  final activity = find.text(l10n.staffActivityTab);
  await ShoppingTest.waitFor(tester, activity);
  await tester.tap(activity);
  await ShoppingTest.waitFor(tester, find.text(l10n.staffAction('product_hidden')));
  expect(find.text(l10n.staffAction('product_shown')), findsWidgets);
  await ShoppingTest.screenshot(tester, binding, 'staff-activity');
  await tester.tap(find.text(l10n.staffPeopleTab));
  final remove = find.byTooltip(l10n.staffRemoveTitle);
  await ShoppingTest.waitFor(tester, remove);
  await tester.tap(remove);
  final confirmRemove = find.widgetWithText(FilledButton, l10n.remove);
  await ShoppingTest.waitFor(tester, confirmRemove);
  await tester.tap(confirmRemove);
  await ShoppingTest.waitUntil(tester, () => remove.evaluate().isEmpty, 'the person to leave');
  final refused = await api.get<Object?>(
    '/seller/products',
    options: customer.copyWith(validateStatus: (_) => true),
  );
  expect(refused.statusCode, 403);
  debugPrint('E2E: the owner read the activity and removed the person, who is refused now');
  expect(tester.takeException(), isNull);
}
