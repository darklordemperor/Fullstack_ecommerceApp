import 'dart:io';

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/login_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/register_screen.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/checkout/domain/repositories/shipping_repository.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/shipping_quote_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/order_detail_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';
import 'package:ecommerce_frontend/features/points/presentation/providers/points_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/seller_apply_screen.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_profile_editor_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/stock_alert_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_product_form_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_profile_editor_screen.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/providers/voucher_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/chat_fakes.dart';
import 'helpers/paged_fakes.dart';
import 'helpers/product_question_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';
import 'helpers/stock_alert_fakes.dart';
import 'helpers/voucher_fakes.dart';

void main() {
  // Product images go through the network image cache, which asks
  // path_provider for a directory; widget tests have no plugin for it.
  setUp(() {
    final cache = Directory.systemTemp.createTempSync('a11y-image-cache');
    addTearDown(() => cache.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cache.path,
    );
  });

  final order = OrderModel.fromJson({
    'id': 'responsive-order',
    'customer_name': responsiveUser.fullName,
    'seller_name': product.sellerName,
    'seller_id': product.sellerId,
    'delivery_address': responsiveUser.address,
    'total_satang': 99999999,
    'status': 'delivered',
    'payment_status': 'paid',
    'items': [
      {'name': product.name, 'quantity': 1, 'price_satang': 99999999},
    ],
  });

  // Flutter's accessibility guidelines on the main screens: every tappable
  // control is labelled and at least 48x48, and text meets WCAG contrast.
  for (final screen in [
    'login',
    'register',
    'checkout',
    'orders',
    'order-detail',
    'profile',
    'seller-dashboard',
    'admin',
  ]) {
    testWidgets('$screen meets the accessibility guidelines', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final semantics = tester.ensureSemantics();
      final container = ProviderContainer.test(
        overrides: [
          authProvider.overrideWith(SignedInAuthStub.new),
          chatRepositoryProvider.overrideWithValue(FakeChatRepository()),
          appSettingsProvider.overrideWith(() => SettingsStub('en')),
          cartProvider.overrideWith(CartStub.new),
          adminStatsProvider.overrideWith(
            (ref) async => {
              'total_users': 999999,
              'total_products': 99999,
              'total_orders': 999999,
              'total_revenue': 9999999,
            },
          ),
          adminUsersProvider.overrideWith(() => FixedAdminUsers([responsiveUser])),
          adminProductsProvider.overrideWith(() => FixedAdminProducts([product])),
          adminOrdersProvider.overrideWith(() => FixedAdminOrders([order])),
          orderRepositoryProvider.overrideWithValue(OrderRepositoryStub(order)),
          addressRepositoryProvider.overrideWithValue(AddressRepositoryStub()),
          sellerStatsProvider.overrideWith(
            (ref) async => {
              'total_products': 99999,
              'total_orders': 99999,
              'total_revenue': 9999999,
            },
          ),
          sellerProductsProvider.overrideWith(() => FixedSellerProducts([product])),
          sellerOrdersProvider.overrideWith(() => FixedSellerOrders([order])),
          sellerAnalyticsProvider.overrideWith((ref) async => SellerAnalyticsModel.fromJson({})),
          sellerCouponsProvider.overrideWith((ref) async => []),
          sellerInventoryMovementsProvider.overrideWith(
            (ref) async => InventoryMovementPage.fromJson({}),
          ),
          sellerRestockWaitingProvider.overrideWith((ref) async => {}),
          productQuestionRepositoryProvider.overrideWithValue(FakeProductQuestionRepository()),
          stockAlertRepositoryProvider.overrideWithValue(FakeStockAlertRepository()),
          sellerProfileEditorProvider.overrideWith(StorefrontEditorStub.new),
          shippingRepositoryProvider.overrideWithValue(_FreeShipping()),
          pointsWalletProvider.overrideWith((ref) async => const PointsWallet(balance: 20)),
          voucherRepositoryProvider.overrideWithValue(
            FakeVoucherRepository(
              suggested: VoucherSuggestion(voucher: walletVoucher('SAVE20'), discountSatang: 10000),
            ),
          ),
        ],
      );
      final Widget home = switch (screen) {
        'login' => const LoginScreen(),
        'register' => const RegisterScreen(),
        'checkout' => const CheckoutScreen(),
        'orders' => const OrdersScreen(),
        'order-detail' => OrderDetailScreen(id: order.id),
        'profile' || 'profile-edit' => const ProfileScreen(),
        'seller-apply' => const SellerApplyScreen(),
        'seller-product' => const SellerProductFormScreen(),
        'seller-profile' => const SellerProfileEditorScreen(),
        'seller-dashboard' => const SellerDashboardScreen(),
        _ => const AdminDashboardScreen(),
      };
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: home,
          ),
        ),
      );
      await tester.pumpUntilSettled();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}

class _FreeShipping implements ShippingRepository {
  @override
  Future<ShippingQuote> quote(List<ShippingQuoteLine> lines) async =>
      const ShippingQuote(sellers: [], shippingSatang: 0);
}
