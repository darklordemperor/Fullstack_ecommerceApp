import 'dart:io';

import 'package:ecommerce_frontend/core/router/main_navigation_shell.dart';
import 'package:ecommerce_frontend/core/router/tab_reselect.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/wishlist_screen.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

/// The floating tab bar draws over its tab's page. Scrolled to the end, the
/// last text of every tab must sit above the bar, not behind it, and
/// tapping the open tab again brings the page back to the top.
void main() {
  // Product images go through the network image cache, which asks
  // path_provider for a directory; widget tests have no plugin for it.
  setUp(() {
    final cache = Directory.systemTemp.createTempSync('overlay-image-cache');
    addTearDown(() => cache.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cache.path,
    );
  });

  // Enough of each list to scroll well past one screen.
  final products = [
    for (int index = 0; index < 12; index++)
      ProductModel(
        id: 'p$index',
        sellerId: product.sellerId,
        sellerName: product.sellerName,
        name: 'Product number $index',
        description: product.description,
        price: 100 + index.toDouble(),
        stock: 5,
        category: 'Electronics',
        images: const [],
      ),
  ];
  final notifications = [
    for (int index = 0; index < 20; index++)
      AppNotificationModel(
        id: 'n$index',
        type: 'back_in_stock',
        title: 'Notification $index',
        body: 'Desk lamp is available again.',
        data: const {'product_id': 'p1'},
        readAt: null,
        createdAt: .utc(2026, 12, 7),
      ),
  ];

  for (final (index, name) in ['home', 'wishlist', 'cart', 'notifications', 'profile'].indexed) {
    for (final size in [const Size(390, 844), const Size(320, 640)]) {
      testWidgets('$name keeps its last item above the bar and scrolls up on reselect at $size', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final Widget page = switch (name) {
          'home' => const HomeScreen(),
          'wishlist' => const WishlistScreen(),
          'cart' => const CartScreen(),
          'notifications' => const NotificationsScreen(),
          _ => const ProfileScreen(),
        };
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(SignedInAuthStub.new),
              appSettingsProvider.overrideWith(() => SettingsStub('en')),
              cartProvider.overrideWith(CartStub.new),
              tabBadgesProvider.overrideWith(TabBadgesStub.new),
              chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
              productsProvider.overrideWith(
                (ref) async => ProductPageModel(items: products, meta: .empty),
              ),
              recentlyViewedProvider.overrideWith((ref) async => const []),
              wishlistProvider.overrideWith((ref) async => products),
              notificationsProvider.overrideWith(
                (ref) async =>
                    NotificationPageModel(items: notifications, meta: .empty, unreadCount: 20),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MainNavigationShell(
                currentIndex: index,
                onSelected: (_) {},
                child: ScrollToTopOnReselect(tab: index, child: page),
              ),
            ),
          ),
        );
        await tester.pumpUntilSettled();

        // The page's main vertical list, scrolled to its end.
        final list = find
            .byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == .down)
            .first;
        final position = tester.state<ScrollableState>(list).position;
        // Lazy lists only estimate their length until the end is built, so
        // keep jumping until the end stops moving.
        for (int jumps = 0; jumps < 10; jumps++) {
          final end = position.maxScrollExtent;
          position.jumpTo(end);
          await tester.pumpUntilSettled();
          if (position.maxScrollExtent == end) break;
        }

        final barTop = tester.getRect(find.byType(MainFloatingNavigationBar)).top;
        final texts = find.descendant(of: list, matching: find.byType(Text));
        final bottoms = [
          for (final element in texts.evaluate())
            if (tester.getRect(find.byElementPredicate((e) => e == element)) case final rect
                when rect.top < size.height && rect.height > 0)
              rect.bottom,
        ];
        expect(bottoms, isNotEmpty, reason: '$name shows text');
        final lastText = bottoms.fold(0.0, (a, b) => a > b ? a : b);
        expect(
          lastText,
          lessThanOrEqualTo(barTop),
          reason: 'the last text of $name is under the bar',
        );

        // The real page attaches to its route's scroll controller, so
        // tapping its open tab again returns it to the top.
        final tabKey = [
          AppWidgetKeys.navHomeTab,
          AppWidgetKeys.navWishlistTab,
          AppWidgetKeys.navCartTab,
          AppWidgetKeys.navNotificationsTab,
          AppWidgetKeys.navAccountTab,
        ][index];
        if (position.maxScrollExtent > 0) {
          await tester.tap(find.byKey(tabKey));
          await tester.pumpUntilSettled();
          expect(position.pixels, position.minScrollExtent, reason: '$name scrolls back up');
        }
      });
    }
  }
}
