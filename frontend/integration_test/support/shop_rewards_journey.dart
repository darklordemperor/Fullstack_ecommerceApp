import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_image_gallery.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// A shop copies a product and sets a day off. A customer reads only the
/// five-star reviews of the product and pays a part of the next order with
/// the points the first one earned.
///
/// The product, the first orders and the reviews come from the API. The
/// fixture gives points right after delivery (`POINTS_DELAY_MINUTES` is 0).
Future<void> shopRewardsJourney(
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
  final profileBefore = await read('/seller/profile', shop);
  final teapotName = 'Rewards teapot $runId';
  final teapotId =
      apiPayload<Map<String, dynamic>>(
            await api.post<Object?>(
              '/products',
              data: {
                'name': teapotName,
                'description': 'Isolated Android journey fixture.',
                'category': 'Home',
                'price': 2000,
                'stock': 10,
                'images': <String>[],
              },
              options: shop,
            ),
          )['id']
          as String;
  addTearDown(() => api.delete<Object?>('/products/$teapotId', options: shop));

  Future<Options> register(String email) async {
    await api.post<Object?>(
      '/auth/register',
      data: {
        'name': 'Android',
        'lastname': 'Rewards',
        'age': 30,
        'gender': 'Other',
        'email': email,
        'address': '1 Rewards Road Bangkok',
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
        'recipient_name': 'Android Rewards',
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
    return customer;
  }

  // Bought, delivered and reviewed by two customers.
  Future<void> buyAndReview(Options customer, int rating, String title) async {
    final checkout = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/cart/buy-now',
        data: {'product_id': teapotId, 'quantity': 1},
        options: Options(headers: {...?customer.headers, 'Idempotency-Key': '$runId-$rating'}),
      ),
    );
    await api.post<Object?>(
      '/payments/mock/confirm',
      data: {'reference': (checkout['payment'] as Map<String, dynamic>)['reference']},
      options: customer,
    );
    final orderId = (checkout['order_ids'] as List<dynamic>).single as String;
    for (final step in const [
      {'status': 'processing'},
      {'status': 'shipped', 'tracking_carrier': 'Kerry', 'tracking_number': 'KER-REWARDS'},
      {'status': 'delivered'},
    ]) {
      await api.put<Object?>('/seller/orders/$orderId/fulfillment', data: step, options: shop);
    }
    await api.put<Object?>(
      '/products/$teapotId/reviews',
      data: {'rating': rating, 'title': title, 'body': 'Written by the journey.'},
      options: customer,
    );
  }

  const good = 'Pours very well';
  const bad = 'The lid is loose';
  final email = 'android-rewards$runId@example.com';
  final customer = await register(email);
  await buyAndReview(customer, 5, good);
  await buyAndReview(await register('android-rewards2$runId@example.com'), 2, bad);

  await tester.pumpWidget(const ProviderScope(child: ShopApp()));
  await binding.convertFlutterSurfaceToImage();
  Future<void> back(Finder expected) => ShoppingTest.back(tester, l10n.navigateBack, expected);

  // The shop starts a new product from this one; it opens for changes.
  await ShoppingTest.signInToApp(tester, 'seller@example.com');
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountSellerDashboardButton);
  final copy = find.byKey(AppWidgetKeys.copyProductButton(teapotId));
  await ShoppingTest.revealInList(tester, copy);
  await tester.tap(copy);
  final copyName = l10n.copyProductName(teapotName);
  await ShoppingTest.waitFor(tester, find.widgetWithText(TextFormField, copyName));
  await ShoppingTest.screenshot(tester, binding, 'product-copy');
  final products = apiPayload<List<dynamic>>(
    await api.get<Object?>('/seller/products', options: shop),
  ).cast<Map<String, dynamic>>();
  final copied = products.singleWhere((product) => product['name'] == copyName);
  addTearDown(() => api.delete<Object?>('/products/${copied['id']}', options: shop));
  expect(copied['hidden'], isTrue);
  expect(copied['stock'], 0);
  final editProfile = find.byTooltip(l10n.editStorefront);
  await back(editProfile);
  debugPrint('E2E: the shop copied a product');

  // It packs nothing on Sundays.
  addTearDown(
    () => api.put<Object?>(
      '/seller/profile',
      data: {...profileBefore, 'closed_weekdays': <int>[], 'closed_dates': <String>[]},
      options: shop,
    ),
  );
  await tester.tap(editProfile);
  final sunday = find.byKey(AppWidgetKeys.shopDayOff(DateTime.sunday));
  await ShoppingTest.waitFor(tester, sunday);
  await ShoppingTest.reveal(tester, sunday);
  await tester.tap(sunday);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'shop-days-off');
  final save = find.text(l10n.saveStorefront);
  await ShoppingTest.reveal(tester, save);
  await tester.tap(save);
  await ShoppingTest.waitApi(
    tester,
    () async =>
        ((await read('/seller/profile', shop))['closed_weekdays'] as List<dynamic>?)
            ?.singleOrNull ==
        DateTime.sunday,
    'the day off',
  );
  await back(editProfile);
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: the shop set a day off');

  // Only the reviews with five stars.
  await ShoppingTest.signInToApp(tester, email);
  final home = find.byKey(AppWidgetKeys.homeScreen);
  final homeList = find.descendant(of: home, matching: find.byType(Scrollable));
  final search = find.byKey(AppWidgetKeys.catalogSearchField);
  await ShoppingTest.waitFor(tester, search);
  await tester.enterText(search, teapotName);
  await ShoppingTest.dismissKeyboard(tester);
  // What the keyboard's search key does; the test cannot press that one.
  tester.widget<TextField>(search).onSubmitted!(teapotName);
  final result = find.descendant(of: find.byType(Card), matching: find.text(teapotName));
  await ShoppingTest.settle(tester);
  await tester.scrollUntilVisible(result, 160, scrollable: homeList.first);
  await tester.ensureVisible(result.first);
  await ShoppingTest.settle(tester);
  await tester.tap(result.first);
  await ShoppingTest.waitFor(tester, find.byType(ProductImageGallery));
  final fiveStars = find.byKey(AppWidgetKeys.reviewStars(5));
  await ShoppingTest.reveal(tester, fiveStars);
  await tester.tap(fiveStars);
  // Far down the page, but built: the finder must also see what is offstage.
  await ShoppingTest.waitUntil(
    tester,
    () =>
        find.text(bad, skipOffstage: false).evaluate().isEmpty &&
        find.text(good, skipOffstage: false).evaluate().isNotEmpty,
    'only the five-star review',
  );
  await ShoppingTest.screenshot(tester, binding, 'reviews-five-stars');
  await back(home);
  debugPrint('E2E: only the reviews with five stars show');

  // 2,000 baht earned 20 points, worth 20 baht of the next order.
  await ShoppingTest.waitApi(
    tester,
    () async => (await read('/users/me/points', customer))['balance'] == 20,
    'the points of the delivered order',
  );
  await api.post<Object?>(
    '/cart/add',
    data: {'product_id': teapotId, 'quantity': 1},
    options: customer,
  );
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navCartTab);
  final box = find.byKey(AppWidgetKeys.cartLineCheckbox('$teapotId:'));
  await ShoppingTest.revealInList(tester, box);
  if (tester.widget<Checkbox>(box).value != true) {
    await tester.tap(box);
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
  await ShoppingTest.waitUntil(
    tester,
    () => tester.widget<FilledButton>(placeOrder).onPressed != null,
    'the shipping quote',
  );
  final usePoints = find.byKey(AppWidgetKeys.checkoutPoints);
  await ShoppingTest.reveal(tester, usePoints);
  await tester.tap(usePoints);
  await ShoppingTest.settle(tester);
  final pointsRow = find.byKey(AppWidgetKeys.checkoutPointsRow);
  await ShoppingTest.reveal(tester, pointsRow);
  expect(find.descendant(of: pointsRow, matching: find.textContaining('20.00')), findsOneWidget);
  await ShoppingTest.screenshot(tester, binding, 'checkout-points');
  await tester.tap(placeOrder);
  await ShoppingTest.waitFor(tester, find.text(l10n.orderDetails));
  await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
  final orders = apiPayload<List<dynamic>>(await api.get<Object?>('/orders', options: customer))
      .cast<Map<String, dynamic>>();
  expect(orders.where((order) => order['points_discount_satang'] == 2000), hasLength(1));
  expect((await read('/users/me/points', customer))['balance'], 0);
  debugPrint('E2E: points paid a part of the order');
  expect(tester.takeException(), isNull);
}
