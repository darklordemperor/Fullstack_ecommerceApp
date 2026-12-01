import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_flow_provider.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'real customer registration, stock validation, payment and order history',
    (tester) async {
      final previousHitTestPolicy = WidgetController.hitTestWarningShouldBeFatal;
      WidgetController.hitTestWarningShouldBeFatal = true;
      addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = previousHitTestPolicy);
      final originalErrorHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        debugPrint(details.toString());
        originalErrorHandler?.call(details);
      };
      addTearDown(() => FlutterError.onError = originalErrorHandler);
      expect(
        const bool.fromEnvironment('E2E_DISPOSABLE'),
        isTrue,
        reason: 'Run only against the disposable ecommerce-e2e Compose fixture.',
      );
      const language = String.fromEnvironment('E2E_LANGUAGE', defaultValue: 'en');
      const thai = language == 'th';
      String text(String en, String th) => thai ? th : en;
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
      final api = Dio(BaseOptions(baseUrl: ApiConstants.baseUrl));
      addTearDown(api.close);
      final sellerLogin = apiPayload<Map<String, dynamic>>(
        await api.post<Object?>(
          '/auth/login',
          data: {'email': 'seller@example.com', 'password': 'abc12345'},
        ),
      );
      final seller =
          Options(headers: {'Authorization': 'Bearer ${sellerLogin['token'] as String}'});
      final runId = DateTime.now().microsecondsSinceEpoch.toString();
      final email = 'android$runId@example.com';
      final productName = 'Android journey headphones $runId';
      Map<String, Object> productBody(int stock) => {
            'name': productName,
            'description': 'Isolated Android shopping regression fixture.',
            'category': 'Electronics',
            'price': 1290,
            'stock': stock,
            'images': <String>[],
          };
      final product = apiPayload<Map<String, dynamic>>(
        await api.post<Object?>(
          '/products',
          data: productBody(3),
          options: seller,
        ),
      );
      final productId = product['id'] as String;
      addTearDown(() async {
        await api.delete<Object?>('/products/$productId', options: seller);
      });
      await tester.pumpWidget(const ProviderScope(child: ShopApp()));
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
      await ShoppingTest.waitFor(
        tester,
        find.text(text("Don't have an account? Register", 'ยังไม่มีบัญชี? สมัครสมาชิก')),
      );
      await tester
          .tap(find.text(text("Don't have an account? Register", 'ยังไม่มีบัญชี? สมัครสมาชิก')));
      await ShoppingTest.waitFor(tester, find.text(text('Create Account', 'สร้างบัญชี')));
      await ShoppingTest.fill(tester, text('Name', 'ชื่อ'), 'Android');
      await ShoppingTest.fill(tester, text('Lastname', 'นามสกุล'), 'Journey');
      await ShoppingTest.fill(tester, text('Age', 'อายุ'), '30');
      await ShoppingTest.fill(
        tester,
        text('Delivery address', 'ที่อยู่จัดส่ง'),
        '123 Bangkok Thailand',
      );
      await ShoppingTest.fill(tester, text('Email', 'อีเมล'), email);
      await ShoppingTest.fill(tester, text('Password', 'รหัสผ่าน'), 'abc12345');
      await ShoppingTest.fill(tester, text('Confirm Password', 'ยืนยันรหัสผ่าน'), 'abc12345');
      await ShoppingTest.waitUntil(
        tester,
        () => tester.view.viewInsets.bottom > 0,
        'native keyboard',
      );
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      await ShoppingTest.screenshot(binding, 'registration-keyboard');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      // Registration requires accepting the current privacy policy.
      final privacy = find.descendant(
        of: find.byKey(AppWidgetKeys.registerPrivacyCheckbox),
        matching: find.byType(Checkbox),
      );
      await ShoppingTest.reveal(tester, privacy);
      await tester.tap(privacy);
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(privacy).value, isTrue);
      final register = find.widgetWithText(ElevatedButton, text('Create account', 'สร้างบัญชี'));
      await ShoppingTest.reveal(tester, register);
      await tester.tap(register);
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
      final token = await storage.read(key: StorageKeys.token);
      expect(token, isNotNull);
      api.options.headers['Authorization'] = 'Bearer ${token as String}';
      final me = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/users/me'));
      expect(me['email'], email);
      final consents = (me['consents'] as List<dynamic>? ?? const [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      expect(
        consents.where(
          (consent) =>
              consent['purpose'] == 'privacy_policy' &&
              consent['granted'] == true &&
              consent['version'] == privacyPolicyVersion,
        ),
        hasLength(1),
        reason: 'registration should record the accepted privacy policy',
      );
      debugPrint('E2E: registration persisted with policy consent; native keyboard verified');

      // The home feed and detail screen use the real product API.
      final card = find.byKey(AppWidgetKeys.productCard(productId));
      await ShoppingTest.waitFor(tester, card);
      await ShoppingTest.reveal(tester, card);
      await tester.tap(card);
      final add = find.byKey(AppWidgetKeys.productAddToCartButton);
      await ShoppingTest.waitFor(tester, add);
      await ShoppingTest.reveal(tester, add);
      await tester.tap(add);
      await ShoppingTest.waitFor(tester, find.text(text('Added to cart', 'เพิ่มลงตะกร้าแล้ว')));
      await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeCartButton));
      await tester.tap(find.byKey(AppWidgetKeys.homeCartButton));
      final line = find.byKey(AppWidgetKeys.cartLineCheckbox('$productId:'));
      await ShoppingTest.waitFor(tester, line);
      final checkout = find.byKey(AppWidgetKeys.cartCheckoutButton);
      expect(tester.widget<FilledButton>(checkout).onPressed, isNull);
      await tester.tap(find.byTooltip(text('Increase quantity', 'เพิ่มจำนวน')));
      await ShoppingTest.waitCartQuantity(tester, api, 2);
      debugPrint('E2E: cart update persisted with quantity 2');
      await tester.tap(line);
      await tester.pump();
      await tester.tap(checkout);
      final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
      await ShoppingTest.waitFor(tester, placeOrder);
      await ShoppingTest.fill(tester, text('Shop voucher', 'โค้ดร้านค้า'), 'INVALID');
      await ShoppingTest.waitUntil(
        tester,
        () => tester.view.viewInsets.bottom > 0,
        'checkout keyboard',
      );
      await ShoppingTest.screenshot(binding, 'checkout-keyboard');
      await ShoppingTest.fill(tester, text('Shop voucher', 'โค้ดร้านค้า'), '');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      // Simulate stock changing after the customer opened the cart.
      await api.put<Object?>('/products/$productId', data: productBody(1), options: seller);
      // Placing the order waits for the shipping quote.
      await ShoppingTest.waitUntil(
        tester,
        () => tester.widget<FilledButton>(placeOrder).onPressed != null,
        'shipping quote',
      );
      await tester.tap(placeOrder);
      final container = ProviderScope.containerOf(tester.element(placeOrder));
      await ShoppingTest.waitUntil(
        tester,
        () => container.read(checkoutFlowProvider).errorSerial > 0,
        'stock validation error',
      );
      await ShoppingTest.waitUntil(
        tester,
        () => tester.widget<FilledButton>(placeOrder).onPressed != null,
        'checkout failure recovery',
      );
      expect(apiPayload<List<dynamic>?>(await api.get<Object?>('/orders')), anyOf(isNull, isEmpty));
      await ShoppingTest.waitFor(
        tester,
        find.textContaining(
          text(
            'Not enough stock is available.',
            'สินค้าในสต็อกไม่เพียงพอ',
          ),
        ),
      );
      await ShoppingTest.waitCartQuantity(tester, api, 2);
      final rejectedProduct =
          apiPayload<Map<String, dynamic>>(await api.get<Object?>('/products/$productId'));
      expect(rejectedProduct['stock'], 1);
      debugPrint('E2E: stock rejection created no orders and preserved cart');

      await api.put<Object?>('/products/$productId', data: productBody(3), options: seller);
      await tester.tap(placeOrder);
      await ShoppingTest.waitFor(tester, find.text(text('Order Details', 'รายละเอียดคำสั่งซื้อ')));
      expect(
        find.textContaining(
          text(
            'Not enough stock is available.',
            'สินค้าในสต็อกไม่เพียงพอ',
          ),
        ),
        findsNothing,
      );
      await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
      final orders = apiPayload<List<dynamic>>(await api.get<Object?>('/orders'));
      expect(orders, hasLength(1));
      final order = Map<String, dynamic>.from(orders.single as Map);
      expect(order['payment_status'], 'paid');
      expect(order['status'], 'paid');
      expect(order['total_satang'], 258000);
      final orderId = order['id'] as String;
      await ShoppingTest.reveal(tester, find.byKey(AppWidgetKeys.orderLine(orderId, 0)));
      final detail = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/orders/$orderId'));
      final items = detail['items'] as List<dynamic>;
      expect((items.single as Map)['quantity'], 2);
      expect((items.single as Map)['product_id'], productId);
      final finalProduct =
          apiPayload<Map<String, dynamic>>(await api.get<Object?>('/products/$productId'));
      expect(finalProduct['stock'], 1);
      final cart = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/cart'));
      expect(cart['items'], anyOf(isNull, isEmpty));
      await ShoppingTest.screenshot(binding, 'paid-order');
      debugPrint('E2E: one paid order, exact total/items, stock 1 and empty cart verified');

      await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
      await ShoppingTest.waitFor(tester, find.text(text('My Orders', 'คำสั่งซื้อของฉัน')));
      final shortId = '#${orderId.substring(orderId.length - 8)}';
      await ShoppingTest.waitFor(tester, find.text(shortId));
      await ShoppingTest.screenshot(binding, 'order-history');
      await tester.tap(find.text(shortId));
      await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
      await ShoppingTest.reveal(tester, find.byKey(AppWidgetKeys.orderLine(orderId, 0)));
      await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
      await ShoppingTest.waitFor(tester, find.text(text('My Orders', 'คำสั่งซื้อของฉัน')));
      await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeProfileButton));
      await tester.tap(find.byKey(AppWidgetKeys.homeProfileButton));
      await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
      await ShoppingTest.waitUntil(
        tester,
        () => find.byType(SnackBar).evaluate().isEmpty,
        'checkout notification dismissal',
      );
      await ShoppingTest.tapProfileLogout(tester);
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
      await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), email);
      await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), 'abc12345');
      await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
      final material = MaterialLocalizations.of(
        tester.element(find.byKey(AppWidgetKeys.homeScreen)),
      );
      await tester.tap(find.byTooltip(material.openAppDrawerTooltip));
      final history = find.text(text('My Orders', 'คำสั่งซื้อของฉัน'));
      await ShoppingTest.waitFor(tester, history);
      await ShoppingTest.reveal(tester, history);
      await tester.tap(history);
      await ShoppingTest.waitFor(tester, find.text(shortId));
      await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeProfileButton));
      expect(
        tester.state<ScaffoldState>(find.byKey(AppWidgetKeys.homeScreen)).isDrawerOpen,
        isFalse,
      );
      await tester.tap(find.byKey(AppWidgetKeys.homeProfileButton));
      await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
      await ShoppingTest.tapProfileLogout(tester);
      await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
      expect(await storage.read(key: StorageKeys.token), isNull);
      expect(tester.takeException(), isNull);
      debugPrint('E2E: order history navigation and new-account login/logout passed');
    },
    tags: ['integration', 'real-backend'],
  );
}

abstract final class ShoppingTest {
  static Future<void> waitUntil(
    WidgetTester tester,
    bool Function() condition,
    String description,
  ) async {
    for (var attempt = 0; attempt < 400; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      if (condition()) {
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 10),
        );
        expect(tester.takeException(), isNull);
        return;
      }
    }
    fail('Timed out waiting for $description');
  }

  static Future<void> waitFor(WidgetTester tester, Finder finder) =>
      waitUntil(tester, () => finder.evaluate().isNotEmpty, finder.toString());

  /// Logout sits below the account actions on the profile; its lazy list
  /// builds the button only once it is scrolled near.
  static Future<void> tapProfileLogout(WidgetTester tester) async {
    final logout = find.byKey(AppWidgetKeys.profileLogoutButton);
    await tester.scrollUntilVisible(
      logout,
      160,
      scrollable:
          find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first,
    );
    await tester.ensureVisible(logout);
    await tester.pumpAndSettle();
    await tester.tap(logout);
  }

  static Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 160, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  static Future<void> fill(WidgetTester tester, String label, String value) async {
    final field = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );
    await reveal(tester, field);
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  static Future<void> waitCartQuantity(WidgetTester tester, Dio api, int expected) async {
    for (var attempt = 0; attempt < 100; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      final cart = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/cart'));
      final items = cart['items'] as List<dynamic>;
      if (items.length == 1 && (items.single as Map)['quantity'] == expected) {
        expect(tester.takeException(), isNull);
        return;
      }
    }
    fail('Cart did not persist quantity $expected');
  }

  static Future<void> screenshot(IntegrationTestWidgetsFlutterBinding binding, String name) async {
    await binding.takeScreenshot(name);
  }
}
