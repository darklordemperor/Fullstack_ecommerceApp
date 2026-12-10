import 'package:ecommerce_frontend/core/router/main_navigation_shell.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/responsive_fixtures.dart';

void main() {
  Future<List<int>> pumpShell(
    WidgetTester tester, {
    required String language,
    Size size = const Size(390, 844),
    FakeChatRepository? chats,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final selected = <int>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => SettingsStub(language)),
          cartProvider.overrideWith(CartStub.new),
          authProvider.overrideWith(SignedInAuthStub.new),
          chatRepositoryProvider.overrideWithValue(chats ?? FakeChatRepository()),
          notificationsProvider.overrideWith(
            (ref) async =>
                const NotificationPageModel(items: [], meta: PageMetaModel.empty, unreadCount: 3),
          ),
        ],
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MainNavigationShell(
            currentIndex: 2,
            onSelected: selected.add,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return selected;
  }

  testWidgets('phones get five bottom tabs with cart and unread badges', (tester) async {
    final selected = await pumpShell(tester, language: 'en');

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    for (final label in ['Home', 'Wishlist', 'Cart', 'Alerts', 'Account']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 2);
    // One product in the cart, three unread notifications.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.navAccountTab));
    await tester.tap(find.byKey(AppWidgetKeys.navHomeTab));
    expect(selected, [4, 0]);
  });

  testWidgets('the Account tab counts unread chats and refreshes them when opened', (tester) async {
    // The signed-in user is an approved seller: their shop's chats count too.
    final chats = FakeChatRepository()
      ..unreadBySide[ChatSide.customer] = 2
      ..unreadBySide[ChatSide.seller] = 5;
    await pumpShell(tester, language: 'en', chats: chats);
    final accountBadge = find.descendant(
      of: find.byKey(AppWidgetKeys.navAccountTab),
      matching: find.text('7'),
    );
    expect(accountBadge, findsOneWidget);
    final callsBefore = chats.unreadCalls;

    chats.unreadBySide[ChatSide.seller] = 0;
    await tester.tap(find.byKey(AppWidgetKeys.navAccountTab));
    await tester.pumpAndSettle();
    expect(chats.unreadCalls, greaterThan(callsBefore));
    expect(
      find.descendant(of: find.byKey(AppWidgetKeys.navAccountTab), matching: find.text('2')),
      findsOneWidget,
    );
  });

  testWidgets('switching tabs clears the message from the tab left behind', (tester) async {
    await pumpShell(tester, language: 'en');
    // An "Added to cart" message would otherwise cover the cart's checkout
    // button after the shopper opens the Cart tab.
    ScaffoldMessenger.of(tester.element(find.byType(NavigationBar)))
        .showSnackBar(const SnackBar(content: Text('Added to cart')));
    await tester.pumpAndSettle();
    expect(find.text('Added to cart'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.navCartTab));
    await tester.pumpAndSettle();
    expect(find.text('Added to cart'), findsNothing);
  });

  testWidgets('Thai tab labels fit at 200% text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpShell(tester, language: 'th', size: const Size(320, 640));

    for (final label in ['หน้าแรก', 'ถูกใจ', 'ตะกร้า', 'แจ้งเตือน', 'บัญชี']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide windows get a navigation rail with the same tabs', (tester) async {
    final selected = await pumpShell(tester, language: 'en', size: const Size(1280, 800));

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.navWishlistTab));
    expect(selected, [1]);
  });
}
