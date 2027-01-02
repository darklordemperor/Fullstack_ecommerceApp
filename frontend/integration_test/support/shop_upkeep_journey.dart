import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/change_products_screen.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'journey_fixture.dart';
import 'shopping_steps.dart';

/// A shop hides two products at once and shows them again, then cancels a
/// paid order it cannot send. The customer gets the money and the points
/// back without asking, and is told why.
Future<void> shopUpkeepJourney(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
) async {
  final fixture = await JourneyFixture.start();
  final JourneyFixture(:l10n, :api, :runId, :shop) = fixture;
  final kettleName = 'Upkeep kettle $runId';
  final kettleId = await fixture.addProduct(kettleName, price: 2000);
  final trayId = await fixture.addProduct('Upkeep tray $runId', price: 300);
  final email = 'android-upkeep$runId@example.com';
  final customer = await fixture.register(email);

  // The first order earns 20 points, which the second one spends.
  await fixture.buy(customer, kettleId, steps: const ['processing', 'shipped', 'delivered']);
  Future<Object?> points() async => (await fixture.read('/users/me/points', customer))['balance'];
  await ShoppingTest.waitApi(
    tester,
    () async => await points() == 20,
    'the points of the delivered order',
  );
  final orderId = await fixture.buy(customer, kettleId, points: 20);
  expect(await points(), 0);
  Future<Map<String, dynamic>> product(String id) => fixture.read('/seller/products/$id', shop);
  expect((await product(kettleId))['stock'], 8);

  await tester.pumpWidget(const ProviderScope(child: ShopApp()));
  await binding.convertFlutterSurfaceToImage();
  Future<void> back(Finder expected) => ShoppingTest.back(tester, l10n.navigateBack, expected);

  await ShoppingTest.signInToApp(tester, 'seller@example.com');
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountSellerDashboardButton);
  final change = find.byKey(AppWidgetKeys.changeProductsOpen);
  await ShoppingTest.waitFor(tester, change);
  await ShoppingTest.revealAndTap(tester, change);
  final page = find.byType(ChangeProductsScreen);
  for (final (button, hidden) in const [
    (AppWidgetKeys.changeProductsHide, true),
    (AppWidgetKeys.changeProductsShow, false),
  ]) {
    for (final id in [trayId, kettleId]) {
      final row = find.byKey(AppWidgetKeys.changeProduct(id));
      await ShoppingTest.waitFor(tester, row);
      await ShoppingTest.revealAndTap(tester, row);
      await ShoppingTest.settle(tester);
    }
    if (hidden) await ShoppingTest.screenshot(tester, binding, 'change-products');
    await tester.tap(find.byKey(button));
    await ShoppingTest.waitApi(
      tester,
      () async =>
          ((await product(trayId))['hidden'] == true) == hidden &&
          ((await product(kettleId))['hidden'] == true) == hidden,
      hidden ? 'both products hidden' : 'both products shown',
    );
    await ShoppingTest.settle(tester);
  }
  expect(page, findsOneWidget);
  await back(change);
  debugPrint('E2E: the shop hid two products at once and showed them again');

  final ordersTab = find.descendant(of: find.byType(TabBar), matching: find.text(l10n.orders));
  await ShoppingTest.revealAndTap(tester, ordersTab);
  final search = find.byKey(AppWidgetKeys.orderSearch);
  await ShoppingTest.waitFor(tester, search);
  await ShoppingTest.settle(tester);
  await tester.enterText(search, orderId.substring(orderId.length - 8));
  await ShoppingTest.dismissKeyboard(tester);
  final cancel = find.byKey(AppWidgetKeys.shopCancelOrder(orderId));
  await ShoppingTest.waitFor(tester, cancel);
  await ShoppingTest.revealAndTap(tester, cancel);
  final reason = find.byKey(AppWidgetKeys.orderCancelReason('outOfStock'));
  await ShoppingTest.waitFor(tester, reason);
  await tester.ensureVisible(reason);
  await ShoppingTest.settle(tester);
  await tester.tap(reason);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'shop-cancel-order');
  final confirm = find.byKey(AppWidgetKeys.orderCancelConfirmButton);
  await tester.ensureVisible(confirm);
  await ShoppingTest.settle(tester);
  await tester.tap(confirm);
  await ShoppingTest.waitApi(
    tester,
    () async => (await fixture.read('/orders/$orderId', customer))['status'] == 'refunded',
    'the money back',
  );
  expect((await product(kettleId))['stock'], 9);
  await ShoppingTest.waitApi(tester, () async => await points() == 20, 'the points back');
  await back(find.byType(ProfileScreen));
  await ShoppingTest.tapProfileLogout(tester);
  debugPrint('E2E: the shop cancelled a paid order; money, points and stock went back');

  await ShoppingTest.signInToApp(tester, email);
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navNotificationsTab);
  final notices = (await fixture.read('/notifications', customer))['items'] as List<dynamic>;
  expect(
    notices.cast<Map<String, dynamic>>().where((item) => item['type'] == 'order_cancelled'),
    hasLength(1),
  );
  final notice = find.widgetWithText(NotificationTile, l10n.orderCancelledNoticeTitle);
  // Newer notices, such as the refund, can push it below the screen.
  await ShoppingTest.waitFor(tester, find.byType(NotificationTile));
  await ShoppingTest.settle(tester);
  await tester.scrollUntilVisible(
    notice,
    160,
    scrollable: find
        .descendant(of: find.byType(NotificationsScreen), matching: find.byType(Scrollable))
        .first,
  );
  await ShoppingTest.settle(tester);
  await tester.tap(notice);
  await ShoppingTest.waitFor(tester, find.text(l10n.orderDetails));
  await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'order-cancelled-by-shop');
  debugPrint('E2E: the customer read why the order was cancelled');
  expect(tester.takeException(), isNull);
}
