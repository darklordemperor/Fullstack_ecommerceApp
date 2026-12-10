import 'dart:io';

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/conversations_screen.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/wishlist_screen.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/presentation/providers/return_provider.dart';
import 'package:ecommerce_frontend/features/returns/presentation/screens/returns_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/product_question_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/return_fakes.dart';

/// Screen-reader checks for the shopping and chat screens the older
/// accessibility test does not cover: every tappable control has a label and
/// a 48 dp target, and text meets contrast, in English and Thai.
void main() {
  // Product images go through the network image cache, which asks
  // path_provider for a directory; widget tests have no plugin for it.
  setUp(() {
    final cache = Directory.systemTemp.createTempSync('screen-reader-image-cache');
    addTearDown(() => cache.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cache.path,
    );
  });

  final notification = AppNotificationModel(
    id: 'n1',
    type: 'back_in_stock',
    title: 'Back in stock',
    body: 'Desk lamp is available again.',
    data: const {'product_id': 'p1'},
    readAt: null,
    createdAt: DateTime.utc(2026, 12, 7),
  );

  for (final language in ['en', 'th']) {
    for (final screen in [
      'catalog',
      'product',
      'cart',
      'wishlist',
      'notifications',
      'chats',
      'chat',
      'returns',
      'shop-returns',
    ]) {
      testWidgets('$screen is usable with a screen reader ($language)', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final semantics = tester.ensureSemantics();
        final chats = FakeChatRepository(
          conversations: [conversation(customerUnread: 2, lastSenderSide: ChatSide.seller)],
          newest: [
            chatMessage('m1', side: ChatSide.seller, body: 'Yes, it is warm white.'),
            chatMessage('m2', body: 'Thanks!', productId: product.id),
          ],
        );
        final container = ProviderContainer.test(
          overrides: [
            authProvider.overrideWith(SignedInAuthStub.new),
            appSettingsProvider.overrideWith(() => SettingsStub(language)),
            cartProvider.overrideWith(CartStub.new),
            chatRepositoryProvider.overrideWithValue(chats),
            returnRepositoryProvider.overrideWithValue(
              FakeReturns([
                returnRequest('r1'),
                returnRequest('r2', status: ReturnStatus.approved),
                returnRequest('r3', status: ReturnStatus.received, kind: ReturnKind.exchange),
              ]),
            ),
            productDetailProvider(product.id).overrideWith((ref) async => product),
            productQuestionRepositoryProvider.overrideWithValue(FakeProductQuestionRepository()),
            productsProvider.overrideWith(
              (ref) async => const ProductPageModel(items: [product], meta: PageMetaModel.empty),
            ),
            recentlyViewedProvider.overrideWith((ref) async => [product]),
            wishlistProvider.overrideWith((ref) async => [product]),
            notificationsProvider.overrideWith(
              (ref) async => NotificationPageModel(
                items: [notification],
                meta: PageMetaModel.empty,
                unreadCount: 1,
              ),
            ),
            reviewsProvider(product.id).overrideWith(
              (ref) async =>
                  const ReviewPageModel(items: [], meta: PageMetaModel.empty, average: 0, count: 0),
            ),
            productSellerSummaryProvider(product.sellerId).overrideWith(SellerSummaryStub.new),
          ],
        );
        final Widget home = switch (screen) {
          'catalog' => const HomeScreen(),
          'product' => ProductDetailScreen(id: product.id),
          'cart' => const CartScreen(),
          'wishlist' => const WishlistScreen(),
          'notifications' => const NotificationsScreen(),
          'chats' => const ConversationsScreen(),
          'returns' => const ReturnsScreen(),
          'shop-returns' => const ReturnsScreen(seller: true),
          _ => const ChatScreen(conversationId: 'c1', title: 'Lamp Shop'),
        };
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: home,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
        // The image cache schedules its own timers; let them run out.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(minutes: 1));
      });
    }
  }
}
