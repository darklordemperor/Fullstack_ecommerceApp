import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/shared_wishlist_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/wishlist_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_image_gallery.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'journey_fixture.dart';
import 'shopping_steps.dart';

/// A customer opens a banner of the home page, shares the wishlist by a link
/// and takes the link back, and confirms that a parcel arrived.
Future<void> customerServiceJourney(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
) async {
  final fixture = await JourneyFixture.start();
  final JourneyFixture(:l10n, :api, :runId) = fixture;
  final lampName = 'Service lamp $runId';
  final lampId = await fixture.addProduct(lampName, price: 500);
  final email = 'android-service$runId@example.com';
  final customer = await fixture.register(email);
  final orderId = await fixture.buy(customer, lampId, steps: const ['processing', 'shipped']);
  await api.put<Object?>('/wishlist/$lampId', options: customer);

  final admin = await fixture.signIn('admin@example.com');
  final bannerTitle = 'Lamps $runId';
  Future<void> saveBanners(List<Map<String, Object?>> items) async {
    final now = await fixture.read('/admin/banners', admin);
    await api.put<Object?>(
      '/admin/banners',
      data: {'version': now['version'], 'items': items},
      options: admin,
    );
  }

  await saveBanners([
    {
      'title_en': bannerTitle,
      'title_th': bannerTitle,
      'link_type': 'product',
      'link_value': lampId,
    },
  ]);
  addTearDown(() => saveBanners(const []));

  final shared = RecordingMarketplaceShare();
  await tester.pumpWidget(
    ProviderScope(
      // The share sheet is native UI the test cannot tap, and the fixture has
      // no public address for links.
      overrides: [
        marketplaceShareGatewayProvider.overrideWithValue(shared),
        marketplaceLinkBuilderProvider.overrideWithValue(
          MarketplaceLinkBuilder(.parse('https://shop.example.test')),
        ),
      ],
      child: const ShopApp(),
    ),
  );
  await binding.convertFlutterSurfaceToImage();
  Future<void> back(Finder expected) => ShoppingTest.back(tester, l10n.navigateBack, expected);

  await ShoppingTest.signInToApp(tester, email);
  final banner = find.descendant(
    of: find.byKey(AppWidgetKeys.homeBanners),
    matching: find.text(bannerTitle),
  );
  await ShoppingTest.waitFor(tester, banner);
  await ShoppingTest.settle(tester);
  await ShoppingTest.screenshot(tester, binding, 'home-banner');
  await tester.tap(banner);
  await ShoppingTest.waitFor(tester, find.byType(ProductImageGallery));
  expect(find.text(lampName), findsWidgets);
  await back(find.byKey(AppWidgetKeys.homeScreen));
  debugPrint('E2E: a banner opened its product');

  // The link works for anyone, without an account, until it is taken back.
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navWishlistTab);
  final share = find.byKey(AppWidgetKeys.wishlistShare);
  await ShoppingTest.waitFor(tester, share);
  await tester.tap(share);
  final send = find.byKey(AppWidgetKeys.wishlistShareSend);
  await ShoppingTest.waitFor(tester, send);
  await ShoppingTest.revealAndTap(tester, send);
  final stop = find.byKey(AppWidgetKeys.wishlistShareStop);
  await ShoppingTest.waitFor(tester, stop);
  await ShoppingTest.waitUntil(tester, () => shared.texts.isNotEmpty, 'the shared link');
  await ShoppingTest.screenshot(tester, binding, 'wishlist-share');
  expect(shared.texts.single, isNot(contains('Android')));
  final code = RegExp(r'/wishlists/([^?\s]+)').firstMatch(shared.texts.single)!.group(1)!;
  await tester.binding.handlePopRoute();
  await ShoppingTest.settle(tester);
  SharedWishlistRoute(code: code).go(tester.element(find.byType(WishlistScreen)));
  final page = find.byType(SharedWishlistScreen);
  await ShoppingTest.waitFor(tester, find.descendant(of: page, matching: find.text(lampName)));
  await ShoppingTest.screenshot(tester, binding, 'shared-wishlist');
  await back(find.byKey(AppWidgetKeys.homeScreen));
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navWishlistTab);
  await ShoppingTest.waitFor(tester, share);
  await tester.tap(share);
  await ShoppingTest.waitFor(tester, stop);
  await ShoppingTest.revealAndTap(tester, stop);
  await ShoppingTest.waitUntil(tester, () => stop.evaluate().isEmpty, 'the link taken back');
  final gone = await api.get<Object?>(
    '/wishlists/$code',
    options: Options(validateStatus: (_) => true),
  );
  expect(gone.statusCode, 404);
  await tester.binding.handlePopRoute();
  await ShoppingTest.settle(tester);
  debugPrint('E2E: the wishlist was shared by a link and taken back');

  // The parcel arrived, so the customer does not wait for the shop to say so.
  await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
  await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
  await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountOrdersButton);
  await ShoppingTest.openOrder(tester, '#${orderId.substring(orderId.length - 8)}');
  final received = find.byKey(AppWidgetKeys.orderReceivedButton);
  await ShoppingTest.revealAndTap(tester, received);
  final confirm = find.byKey(AppWidgetKeys.orderReceivedConfirm);
  await ShoppingTest.waitFor(tester, confirm);
  await ShoppingTest.screenshot(tester, binding, 'order-received');
  await ShoppingTest.revealAndTap(tester, confirm);
  await ShoppingTest.waitApi(
    tester,
    () async => (await fixture.read('/orders/$orderId', customer))['status'] == 'delivered',
    'the order the customer received',
  );
  await ShoppingTest.waitUntil(tester, () => received.evaluate().isEmpty, 'the button to go');
  debugPrint('E2E: the customer confirmed that the order arrived');
  expect(tester.takeException(), isNull);
}

/// Records the links the app hands to the share sheet.
class RecordingMarketplaceShare implements MarketplaceShareGateway {
  final texts = <String>[];

  @override
  Future<ShareResult> share({
    required String title,
    required String text,
    required Rect origin,
  }) async {
    texts.add(text);
    return const ShareResult('', .success);
  }
}
