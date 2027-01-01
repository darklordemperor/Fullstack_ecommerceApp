import 'dart:async';

import 'package:ecommerce_frontend/core/push/push_gateway.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_preferences.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/push/domain/repositories/push_repository.dart';
import 'package:ecommerce_frontend/features/push/presentation/providers/push_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

class _FakePushGateway implements PushGateway {
  _FakePushGateway({this.launchMessage});

  final PushMessage? launchMessage;

  final tokenController = StreamController<String>.broadcast();
  final foregroundController = StreamController<PushMessage>.broadcast();
  final openedController = StreamController<PushMessage>.broadcast();

  int permissionCalls = 0;
  int unregisterCalls = 0;

  @override
  bool get isAvailable => true;

  @override
  Future<bool> requestPermission() async {
    permissionCalls++;
    return true;
  }

  /// Like the plugin, registering reports the installation ID on
  /// [registrations] rather than returning it.
  @override
  Future<void> register() async => tokenController.add('fid:device:1');

  @override
  Stream<String> get registrations => tokenController.stream;

  @override
  Stream<PushMessage> get foregroundMessages => foregroundController.stream;

  @override
  Stream<PushMessage> get openedMessages => openedController.stream;

  @override
  Future<PushMessage?> initialMessage() async => launchMessage;

  @override
  Future<void> unregister() async {
    unregisterCalls++;
  }

  Future<void> dispose() async {
    await tokenController.close();
    await foregroundController.close();
    await openedController.close();
  }
}

class _FakePushRepository implements PushRepository {
  _FakePushRepository({this.shouldFailLoad = false});

  PushPreferences storedPreferences = const PushPreferences();
  bool shouldFailLoad;
  final List<String> registeredTokens = [];
  final List<String> deletedTokens = [];
  final List<PushPreferences> savedPreferences = [];

  @override
  Future<void> registerToken(String token) async {
    registeredTokens.add(token);
  }

  @override
  Future<void> deleteToken(String token) async {
    deletedTokens.add(token);
  }

  @override
  Future<PushPreferences> preferences() async {
    if (shouldFailLoad) {
      throw Exception('network error');
    }
    return storedPreferences;
  }

  @override
  Future<PushPreferences> updatePreferences(PushPreferences preferences) async {
    storedPreferences = preferences;
    savedPreferences.add(preferences);
    return preferences;
  }
}

void main() {
  test('PushPreferences parses, toggles and serializes categories', () {
    const defaults = PushPreferences();
    expect(defaults.allows(.orders), isTrue);
    expect(defaults.allows(.stockAlerts), isTrue);
    expect(defaults.allows(.questions), isTrue);
    expect(defaults.allows(.shops), isTrue);
    expect(defaults.allows(.wishlistDeals), isTrue);

    final updated = defaults.withCategory(.stockAlerts, enabled: false);
    expect(updated.stockAlerts, isFalse);
    expect(updated.orders, isTrue);
    expect(PushPreferences.fromJson(updated.toJson()), equals(updated));
    final noDeals = defaults.withCategory(.wishlistDeals, enabled: false);
    expect(noDeals.toJson()['wishlist_deals'], equals(false));
    expect(noDeals, isNot(equals(defaults)));
    final noEmails = defaults.withCategory(.orderEmails, enabled: false);
    expect(noEmails.toJson()['order_emails'], equals(false));
    expect(noEmails, isNot(equals(defaults)));
    expect(PushPreferences.fromJson(const {}).orderEmails, isTrue);
    final noReminders = defaults.withCategory(.reviewReminders, enabled: false);
    expect(noReminders.toJson()['review_reminders'], equals(false));
    expect(noReminders, isNot(equals(defaults)));
    expect(PushPreferences.fromJson(const {}).reviewReminders, isTrue);
    final noCart = defaults.withCategory(.cartReminders, enabled: false);
    expect(noCart.toJson()['cart_reminders'], equals(false));
    expect(noCart, isNot(equals(defaults)));
    expect(PushPreferences.fromJson(const {}).cartReminders, isTrue);
    final noExpiry = defaults.withCategory(.expiryReminders, enabled: false);
    expect(noExpiry.toJson()['expiry_reminders'], equals(false));
    expect(noExpiry, isNot(equals(defaults)));
    expect(PushPreferences.fromJson(const {}).expiryReminders, isTrue);
    // An API without the field (older backend) keeps the switch on.
    expect(
      PushPreferences.fromJson(const {'orders': true, 'stock_alerts': true}).wishlistDeals,
      isTrue,
    );
  });

  test('PushTarget resolves product, order, orders and inbox routes', () {
    expect(
      PushTarget.fromData(const {'type': 'back_in_stock', 'product_id': 'p-42'}),
      equals(const ProductPushTarget('p-42')),
    );
    expect(
      PushTarget.fromData(const {'type': 'shipment', 'order_id': 'ord-7'}),
      equals(const OrderPushTarget('ord-7')),
    );
    expect(PushTarget.fromData(const {'type': 'payment'}), isA<OrdersPushTarget>());
    // It names a product, but what the customer wants is the cart.
    expect(
      PushTarget.fromData(const {'type': 'cart_reminder', 'product_id': 'p-42'}),
      isA<CartPushTarget>(),
    );
    expect(
      PushTarget.fromData(const {'type': 'support', 'ticket_id': 't-1'}),
      isA<NotificationsPushTarget>(),
    );
  });

  test('PushLifecycle registers, refreshes, handles messages and unregisters on logout', () async {
    final gateway = _FakePushGateway(
      launchMessage: const PushMessage(
        title: 'Shipped',
        body: 'On the way',
        data: {'type': 'shipment', 'order_id': 'ord-9'},
      ),
    );
    final repo = _FakePushRepository();
    addTearDown(gateway.dispose);

    final container = ProviderContainer(
      overrides: [
        pushGatewayProvider.overrideWithValue(gateway),
        pushRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await container.read(pushLifecycleProvider.notifier).syncForSignedInUser();
    // The installation ID arrives on the registrations stream.
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(gateway.permissionCalls, 1);
    expect(repo.registeredTokens, ['fid:device:1']);
    expect(container.read(pushLifecycleProvider).registeredToken, 'fid:device:1');
    expect(
      container.read(pushLifecycleProvider).pendingTarget,
      equals(const OrderPushTarget('ord-9')),
    );

    // A reinstall or cleared data gives the app instance a new ID.
    gateway.tokenController.add('fid:device:2');
    gateway.foregroundController.add(
      const PushMessage(
        title: 'Restocked',
        body: 'Lamp is back',
        data: {'type': 'back_in_stock', 'product_id': 'p-1'},
      ),
    );
    gateway.openedController.add(
      const PushMessage(
        title: 'Answered',
        body: 'Seller replied',
        data: {'type': 'question_answered', 'product_id': 'p-2'},
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(repo.registeredTokens, ['fid:device:1', 'fid:device:2']);
    final state = container.read(pushLifecycleProvider);
    expect(state.registeredToken, 'fid:device:2');
    expect(state.foregroundSerial, 1);
    expect(state.lastForegroundMessage?.displayText, 'Restocked\nLamp is back');
    expect(state.pendingTarget, equals(const ProductPushTarget('p-2')));

    await container.read(pushLifecycleProvider.notifier).unregisterCurrentDevice();
    expect(repo.deletedTokens, ['fid:device:2']);
    expect(gateway.unregisterCalls, 1);
    expect(container.read(pushLifecycleProvider).registeredToken, isNull);
  });

  test('PushLifecycle is a no-op when PushGateway is disabled', () async {
    final repo = _FakePushRepository();
    final container = ProviderContainer(
      overrides: [
        pushGatewayProvider.overrideWithValue(const DisabledPushGateway()),
        pushRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await container.read(pushLifecycleProvider.notifier).syncForSignedInUser();
    expect(repo.registeredTokens, isEmpty);
    expect(container.read(pushLifecycleProvider).registeredToken, isNull);
  });

  testWidgets('NotificationsScreen toggles push preferences and saves category changes', (
    tester,
  ) async {
    final repo = _FakePushRepository(shouldFailLoad: true);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          appSettingsProvider.overrideWith(() => SettingsStub('en')),
          pushRepositoryProvider.overrideWithValue(repo),
          notificationsProvider.overrideWith(
            (ref) async => const NotificationPageModel(items: [], meta: .empty, unreadCount: 0),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotificationsScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    expect(find.byKey(AppWidgetKeys.pushPreferencesCard), findsNothing);

    // Open push preferences; first load fails and Retry recovers.
    await tester.tap(find.byKey(AppWidgetKeys.notificationsPushSettingsButton));
    await tester.pumpUntilSettled();
    expect(find.text('Could not load notification preferences.'), findsOneWidget);

    repo.shouldFailLoad = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpUntilSettled();
    expect(find.byKey(AppWidgetKeys.pushPrefStockAlertsSwitch), findsOneWidget);

    // Turn off stock alerts and confirm repository persistence + snackbar.
    await tester.tap(find.byKey(AppWidgetKeys.pushPrefStockAlertsSwitch));
    await tester.pumpUntilSettled();
    expect(repo.savedPreferences.single.stockAlerts, isFalse);
    expect(find.text('Notification preferences saved.'), findsOneWidget);

    // Wishlist deals have their own switch (the snackbar would cover it).
    ScaffoldMessenger.of(tester.element(find.byKey(AppWidgetKeys.pushPreferencesCard)))
        .hideCurrentSnackBar();
    await tester.pumpUntilSettled();
    await tester.ensureVisible(find.byKey(AppWidgetKeys.pushPrefWishlistDealsSwitch));
    await tester.tap(find.byKey(AppWidgetKeys.pushPrefWishlistDealsSwitch));
    await tester.pumpUntilSettled();
    expect(repo.savedPreferences.last.wishlistDeals, isFalse);
    expect(repo.savedPreferences.last.stockAlerts, isFalse);

    // So do order emails.
    ScaffoldMessenger.of(tester.element(find.byKey(AppWidgetKeys.pushPreferencesCard)))
        .hideCurrentSnackBar();
    await tester.pumpUntilSettled();
    await tester.ensureVisible(find.byKey(AppWidgetKeys.orderEmailsSwitch));
    await tester.tap(find.byKey(AppWidgetKeys.orderEmailsSwitch));
    await tester.pumpUntilSettled();
    expect(repo.savedPreferences.last.orderEmails, isFalse);
    await tester.ensureVisible(find.byKey(AppWidgetKeys.reviewRemindersSwitch));
    await tester.tap(find.byKey(AppWidgetKeys.reviewRemindersSwitch));
    await tester.pumpUntilSettled();
    expect(repo.savedPreferences.last.reviewReminders, isFalse);
    await tester.ensureVisible(find.byKey(AppWidgetKeys.cartRemindersSwitch));
    await tester.tap(find.byKey(AppWidgetKeys.cartRemindersSwitch));
    await tester.pumpUntilSettled();
    expect(repo.savedPreferences.last.cartReminders, isFalse);
    expect(repo.savedPreferences.last.orders, isTrue);
  });

  testWidgets('PushPreferencesCard fits at 320px Thai 200% text scale without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakePushRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => SettingsStub('th')),
          pushRepositoryProvider.overrideWithValue(repo),
          notificationsProvider.overrideWith(
            (ref) async => const NotificationPageModel(items: [], meta: .empty, unreadCount: 0),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('th'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const MediaQuery(
            data: MediaQueryData(size: Size(320, 700), textScaler: .linear(2.0)),
            child: NotificationsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    await tester.tap(find.byKey(AppWidgetKeys.notificationsPushSettingsButton));
    await tester.pumpUntilSettled();

    expect(find.byKey(AppWidgetKeys.pushPreferencesCard), findsOneWidget);
    await tester.ensureVisible(find.byKey(AppWidgetKeys.pushPrefWishlistDealsSwitch));
    await tester.pumpUntilSettled();
    expect(find.text('ดีลสินค้าในรายการโปรด'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
