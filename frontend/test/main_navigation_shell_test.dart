import 'dart:math' as math;

import 'package:ecommerce_frontend/core/router/main_navigation_shell.dart';
import 'package:ecommerce_frontend/core/router/tab_reselect.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/core/theme/app_visuals.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  Future<List<int>> pumpShell(
    WidgetTester tester, {
    required String language,
    Size size = const Size(390, 844),
    FakeChatRepository? chats,
    Future<NotificationPageModel> Function()? notifications,
    ThemeData? theme,
    Widget page = const SizedBox.expand(),
    // Rebuild with the tapped tab open, as the router does.
    bool followSelection = false,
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
          tabBadgesProvider.overrideWith(TabBadgesStub.new),
          authProvider.overrideWith(SignedInAuthStub.new),
          chatRepositoryProvider.overrideWithValue(chats ?? FakeChatRepository()),
          growthRepositoryProvider.overrideWithValue(_Notifications(notifications)),
        ],
        child: MaterialApp(
          theme: theme,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) => MainNavigationShell(
              currentIndex: selected.isNotEmpty && followSelection ? selected.last : 2,
              onSelected: (index) => setState(() => selected.add(index)),
              child: page,
            ),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    return selected;
  }

  testWidgets('phones get five bottom tabs with cart and unread badges', (tester) async {
    final selected = await pumpShell(tester, language: 'en');

    expect(find.byType(MainFloatingNavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    for (final label in ['Home', 'Wishlist', 'Cart', 'Alerts', 'Account']) {
      expect(find.text(label), findsOneWidget);
    }
    final tabs = tester.widgetList<MainNavigationTab>(find.byType(MainNavigationTab));
    expect([for (final tab in tabs) tab.selected], [false, false, true, false, false]);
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
    await tester.pumpUntilSettled();
    expect(chats.unreadCalls, greaterThan(callsBefore));
    expect(
      find.descendant(of: find.byKey(AppWidgetKeys.navAccountTab), matching: find.text('2')),
      findsOneWidget,
    );
  });

  // Found on the native Android journey: the session keeps the list, so a
  // back-in-stock alert written after it loaded never showed.
  testWidgets('opening the Notifications tab shows notifications written since it loaded', (
    tester,
  ) async {
    int fetches = 0;
    await pumpShell(
      tester,
      language: 'en',
      notifications: () async {
        fetches++;
        return NotificationPageModel(
          items: const [],
          meta: .empty,
          unreadCount: fetches > 1 ? 1 : 0,
        );
      },
      // The tab that has loaded its list before.
      page: Consumer(builder: (_, ref, _) => Text('${ref.watch(notificationsProvider).isLoading}')),
    );
    expect(fetches, 1);

    await tester.tap(find.byKey(AppWidgetKeys.navNotificationsTab));
    await tester.pumpUntilSettled();

    expect(fetches, 2);
    expect(
      find.descendant(of: find.byKey(AppWidgetKeys.navNotificationsTab), matching: find.text('1')),
      findsOneWidget,
    );
  });

  testWidgets('switching tabs clears the message from the tab left behind', (tester) async {
    await pumpShell(tester, language: 'en');
    // An "Added to cart" message would otherwise cover the cart's checkout
    // button after the shopper opens the Cart tab.
    ScaffoldMessenger.of(tester.element(find.byType(MainFloatingNavigationBar)))
        .showSnackBar(const SnackBar(content: Text('Added to cart')));
    await tester.pumpUntilSettled();
    expect(find.text('Added to cart'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.navCartTab));
    await tester.pumpUntilSettled();
    expect(find.text('Added to cart'), findsNothing);
  });

  testWidgets('the phone tab bar floats over the content in a rounded gradient card', (
    tester,
  ) async {
    await pumpShell(tester, language: 'en');

    expect(tester.widget<Scaffold>(find.byType(Scaffold).first).extendBody, isTrue);
    final card = find.descendant(
      of: find.byType(MainFloatingNavigationBar),
      matching: find.byType(DecoratedBox),
    );
    final decoration = tester.widget<DecoratedBox>(card.first).decoration as BoxDecoration;
    expect(decoration.borderRadius, MainFloatingNavigationBar.radius);
    expect(decoration.gradient, AppVisuals.light.brandGradient);
    expect(decoration.boxShadow, isNotEmpty);
    // Inset from the screen edges and the bottom, so content shows around it.
    final tabBar = tester.getRect(card.first);
    expect(tabBar.left, greaterThan(0));
    expect(tabBar.right, lessThan(390));
    expect(tabBar.bottom, lessThan(844));
  });

  testWidgets('the selected tab is a circle holding icon and label in the primary colour', (
    tester,
  ) async {
    await pumpShell(tester, language: 'en');
    final primary = Theme.of(tester.element(find.byType(MainFloatingNavigationBar)))
        .colorScheme
        .primary;

    final indicator = find.byKey(AppWidgetKeys.navSelectedIndicator);
    final circle = tester.getRect(indicator);
    final decoration =
        tester
                .widget<DecoratedBox>(
                  find.descendant(of: indicator, matching: find.byType(DecoratedBox)),
                )
                .decoration
            as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(circle.width, moreOrLessEquals(circle.height));
    // Centred on the open tab (Cart).
    expect(
      circle.center.dx,
      moreOrLessEquals(tester.getCenter(find.byKey(AppWidgetKeys.navCartTab)).dx),
    );
    // Every corner of the label and the icon lies inside the circle, and
    // each tab's label inside its own circle-sized tap area.
    bool inside(Offset point) => (point - circle.center).distance <= circle.width / 2;
    for (final part in [find.text('Account'), find.text('Cart')]) {
      final partCircle = tester.getRect(
        find.ancestor(of: part, matching: find.byType(AspectRatio)).first,
      );
      final rect = tester.getRect(part);
      for (final corner in [rect.topLeft, rect.topRight, rect.bottomLeft, rect.bottomRight]) {
        expect((corner - partCircle.center).distance, lessThanOrEqualTo(partCircle.width / 2));
      }
    }
    final icon = tester.getRect(find.byIcon(Icons.shopping_bag_rounded));
    expect([icon.topLeft, icon.topRight, icon.bottomLeft, icon.bottomRight].every(inside), isTrue);
    expect(tester.widget<Icon>(find.byIcon(Icons.shopping_bag_rounded)).color, primary);
    expect(tester.widget<Text>(find.text('Cart')).style?.color, primary);
    // Unselected tabs keep their outlined icon, not the primary colour.
    expect(tester.widget<Icon>(find.byIcon(Icons.home_outlined)).color, isNot(primary));
  });

  // White at reduced opacity fell to about 4:1 on the gradient's lightest
  // red. Colours are read from the drawn widgets, blended over each stop.
  for (final (name, theme) in [('light', AppTheme.light()), ('dark', AppTheme.dark())]) {
    testWidgets('tab labels, icons and badges meet 4.5:1 contrast ($name theme)', (tester) async {
      await pumpShell(tester, language: 'en', theme: theme);
      final visuals = theme.extension<AppVisuals>()!;
      final scheme = theme.colorScheme;

      void expectReadable(Color foreground, Color background, String what) {
        final drawn = Color.alphaBlend(foreground, background);
        expect(_contrastRatio(drawn, background), greaterThanOrEqualTo(4.5), reason: what);
      }

      // Unselected tabs sit on the gradient, wherever it lands.
      for (final stop in visuals.brandGradient.colors) {
        expectReadable(
          tester.widget<Text>(find.text('Home')).style!.color!,
          stop,
          'label on $stop',
        );
        expectReadable(
          tester.widget<Icon>(find.byIcon(Icons.home_outlined)).color!,
          stop,
          'icon on $stop',
        );
      }
      // The selected tab draws on its surface circle.
      expectReadable(
        tester.widget<Text>(find.text('Cart')).style!.color!,
        scheme.surface,
        'selected',
      );
      // Badges on the gradient: number on the badge, and the badge against the bar.
      final alertsBadge = tester.widget<Badge>(
        find.descendant(
          of: find.byKey(AppWidgetKeys.navNotificationsTab),
          matching: find.byType(Badge),
        ),
      );
      expectReadable(alertsBadge.textColor!, alertsBadge.backgroundColor!, 'badge number');
    });
  }

  testWidgets('screen readers hear each tab as one node with its badge meaning and position', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpShell(tester, language: 'en');

    // One product in the cart, three unread notifications, no unread chats.
    expect(
      tester.getSemantics(find.byKey(AppWidgetKeys.navCartTab)),
      matchesSemantics(
        label: 'Cart, 1 item, Tab 3 of 5',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(AppWidgetKeys.navNotificationsTab)),
      matchesSemantics(
        label: 'Alerts, 3 unread notifications, Tab 4 of 5',
        isButton: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(AppWidgetKeys.navAccountTab)).label,
      'Account, Tab 5 of 5',
    );

    // The semantics tap opens the tab like a finger tap does.
    final selected = await pumpShell(tester, language: 'en');
    tester.semantics.tap(find.semantics.byLabel('Wishlist, Tab 2 of 5'));
    expect(selected, [1]);
    semantics.dispose();
  });

  testWidgets('Thai screen-reader labels are translated', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpShell(tester, language: 'th');
    final th = lookupAppLocalizations(const Locale('th'));

    final label = tester.getSemantics(find.byKey(AppWidgetKeys.navNotificationsTab)).label;
    expect(label, startsWith('${th.navNotificationsTab}, ${th.navUnreadNotifications(3)}, '));
    expect(label, isNot(contains('Tab')));
    semantics.dispose();
  });

  testWidgets('tapping the open tab scrolls its page back to the top', (tester) async {
    // The page's list attaches to the route's PrimaryScrollController, as
    // the real tab pages do inside their routes.
    final selected = await pumpShell(
      tester,
      language: 'en',
      page: ScrollToTopOnReselect(
        tab: 2,
        child: ListView.builder(
          itemCount: 60,
          itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
        ),
      ),
    );
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(1500);
    await tester.pump();

    // Another tab: the page keeps its place.
    await tester.tap(find.byKey(AppWidgetKeys.navHomeTab));
    await tester.pumpUntilSettled();
    expect(position.pixels, 1500);

    // The open tab (Cart): back to the top, and the route is still asked to
    // return to its first page.
    await tester.tap(find.byKey(AppWidgetKeys.navCartTab));
    await tester.pumpUntilSettled();
    expect(position.pixels, 0);
    expect(selected, [0, 2]);
  });

  testWidgets('the circle slides to the tapped tab and the colour follows it', (tester) async {
    await pumpShell(tester, language: 'en', followSelection: true);
    final indicator = find.byKey(AppWidgetKeys.navSelectedIndicator);
    final cartX = tester.getCenter(find.byKey(AppWidgetKeys.navCartTab)).dx;
    final homeX = tester.getCenter(find.byKey(AppWidgetKeys.navHomeTab)).dx;
    expect(tester.getCenter(indicator).dx, moreOrLessEquals(cartX));

    await tester.tap(find.byKey(AppWidgetKeys.navHomeTab));
    await tester.pump();
    await tester.pump(MainFloatingNavigationBar.slide ~/ 2);
    final midway = tester.getCenter(indicator).dx;
    expect(midway, lessThan(cartX));
    expect(midway, greaterThan(homeX));

    await tester.pumpUntilSettled();
    expect(tester.getCenter(indicator).dx, moreOrLessEquals(homeX));
    final primary = Theme.of(tester.element(indicator)).colorScheme.primary;
    expect(tester.widget<Text>(find.text('Home')).style?.color, primary);
    expect(tester.widget<Text>(find.text('Cart')).style?.color, isNot(primary));
  });

  testWidgets('with reduced motion the circle moves at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpShell(tester, language: 'en', followSelection: true);

    await tester.tap(find.byKey(AppWidgetKeys.navHomeTab));
    await tester.pump();
    await tester.pump();
    expect(
      tester.getCenter(find.byKey(AppWidgetKeys.navSelectedIndicator)).dx,
      moreOrLessEquals(tester.getCenter(find.byKey(AppWidgetKeys.navHomeTab)).dx),
    );
  });

  testWidgets('changing tabs gives a selection tick; tapping the open tab does not', (
    tester,
  ) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpShell(tester, language: 'en', followSelection: true);

    await tester.tap(find.byKey(AppWidgetKeys.navHomeTab));
    await tester.pumpUntilSettled();
    expect(haptics, ['HapticFeedbackType.selectionClick']);

    await tester.tap(find.byKey(AppWidgetKeys.navHomeTab));
    await tester.pumpUntilSettled();
    expect(haptics, hasLength(1));
  });

  group('the bar hides while the page scrolls down', () {
    // Test-only keys for widgets this test builds itself.
    final railKey = GlobalKey();
    final tabBarKey = GlobalKey();
    final longList = ListView.builder(
      itemCount: 61,
      itemBuilder: (_, row) => row > 0
          ? ListTile(title: Text('Row ${row - 1}'))
          : SizedBox(
              height: 120,
              child: ListView.builder(
                key: railKey,
                scrollDirection: .horizontal,
                itemCount: 20,
                itemBuilder: (_, i) => SizedBox(width: 120, child: Text('Card $i')),
              ),
            ),
    );
    bool barShown(WidgetTester tester) =>
        tester.getRect(find.byType(MainFloatingNavigationBar)).top < 844;

    testWidgets('down hides it, up brings it back', (tester) async {
      await pumpShell(tester, language: 'en', page: longList);
      expect(barShown(tester), isTrue);

      await tester.drag(find.text('Row 3'), const Offset(0, -300));
      await tester.pumpUntilSettled();
      expect(barShown(tester), isFalse);
      // Its space stays reserved, so the page does not jump.
      final page = find.byType(NotificationListener<UserScrollNotification>);
      expect(MediaQuery.paddingOf(tester.element(page)).bottom, greaterThan(0));

      await tester.drag(find.text('Row 8'), const Offset(0, 80));
      await tester.pumpUntilSettled();
      expect(barShown(tester), isTrue);
    });

    testWidgets('a sideways product rail leaves it alone', (tester) async {
      await pumpShell(tester, language: 'en', page: longList);
      await tester.drag(find.byKey(railKey), const Offset(-300, 0));
      await tester.pumpUntilSettled();
      expect(barShown(tester), isTrue);
    });

    testWidgets('screen-reader users always keep it', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        accessibleNavigation: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpShell(tester, language: 'en', page: longList);
      await tester.drag(find.text('Row 3'), const Offset(0, -300));
      await tester.pumpUntilSettled();
      expect(barShown(tester), isTrue);
    });

    testWidgets('opening another tab brings it back', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      int tab = 0;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return MainHideOnScrollScaffold(
                currentIndex: tab,
                body: longList,
                tabBar: SizedBox(key: tabBarKey, height: 80),
              );
            },
          ),
        ),
      );
      Rect tabBar() => tester.getRect(find.byKey(tabBarKey));
      await tester.drag(find.text('Row 3'), const Offset(0, -300));
      await tester.pumpUntilSettled();
      expect(tabBar().top, greaterThanOrEqualTo(844));

      // A push notification opens another tab without a tap on the bar.
      rebuild(() => tab = 3);
      await tester.pumpUntilSettled();
      expect(tabBar().bottom, lessThanOrEqualTo(844));
    });
  });

  // Found on the native Android run: at 200% Thai each tab shrank its own
  // icon and label to fit, so the five came out at different sizes.
  testWidgets('large text shrinks all five tabs alike', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpShell(tester, language: 'th', size: const Size(320, 640));

    final tabs = [
      AppWidgetKeys.navHomeTab,
      AppWidgetKeys.navWishlistTab,
      AppWidgetKeys.navCartTab,
      AppWidgetKeys.navNotificationsTab,
      AppWidgetKeys.navAccountTab,
    ];
    Size drawn(Finder finder) {
      final box = tester.renderObject<RenderBox>(finder);
      // Size on screen, after any FittedBox scaling.
      final corner = box.localToGlobal(Offset(box.size.width, box.size.height));
      return Size(corner.dx - box.localToGlobal(.zero).dx, corner.dy - box.localToGlobal(.zero).dy);
    }

    final iconSizes = [
      for (final tab in tabs)
        drawn(find.descendant(of: find.byKey(tab), matching: find.byType(Icon))),
    ];
    final labelHeights = [
      for (final tab in tabs)
        drawn(find.descendant(of: find.byKey(tab), matching: find.byType(Text)).last).height,
    ];
    for (final size in iconSizes) {
      expect(size.width, moreOrLessEquals(iconSizes.first.width, epsilon: .01));
    }
    for (final height in labelHeights) {
      expect(height, moreOrLessEquals(labelHeights.first, epsilon: .01));
    }
    // And no tab needed its own extra shrinking: the icon keeps its size.
    expect(iconSizes.first.width, moreOrLessEquals(MainNavigationTab.iconSize, epsilon: .01));
    expect(tester.takeException(), isNull);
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

    expect(find.byType(MainFloatingNavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);

    await tester.tap(find.byKey(AppWidgetKeys.navWishlistTab));
    expect(selected, [1]);
  });
}

/// WCAG contrast ratio of two opaque colours.
double _contrastRatio(Color first, Color second) {
  final a = first.computeLuminance();
  final b = second.computeLuminance();
  return (math.max(a, b) + .05) / (math.min(a, b) + .05);
}

class _Notifications extends Fake implements GrowthRepository {
  _Notifications(this._load);

  final Future<NotificationPageModel> Function()? _load;

  @override
  Future<NotificationPageModel> notifications() =>
      _load?.call() ?? .value(const NotificationPageModel(items: [], meta: .empty, unreadCount: 3));
}
