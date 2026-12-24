import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/login_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/register_screen.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/order_detail_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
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
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';
import 'helpers/product_question_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';
import 'helpers/stock_alert_fakes.dart';

void main() {
  final scenarios = [
    (size: const Size(320, 640), scale: 1.0, language: 'en', dark: false, keyboard: 0.0),
    (size: const Size(320, 640), scale: 2.0, language: 'th', dark: false, keyboard: 0.0),
    (size: const Size(390, 844), scale: 2.0, language: 'en', dark: false, keyboard: 300.0),
    (size: const Size(768, 1024), scale: 2.0, language: 'th', dark: true, keyboard: 300.0),
    (size: const Size(840, 900), scale: 2.0, language: 'en', dark: false, keyboard: 0.0),
    (size: const Size(1440, 900), scale: 1.0, language: 'en', dark: false, keyboard: 0.0),
    (size: const Size(640, 360), scale: 2.0, language: 'th', dark: true, keyboard: 160.0),
  ];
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

  for (final scenario in scenarios) {
    for (final screen in [
      'login',
      'register',
      'checkout',
      'orders',
      'order-detail',
      'profile',
      'profile-edit',
      'seller-apply',
      'seller-product',
      'seller-profile',
      'seller-dashboard',
      'admin',
    ]) {
      testWidgets('$screen fits $scenario', (tester) async {
        tester.view.physicalSize = scenario.size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final errors = <FlutterErrorDetails>[];
        final originalHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          originalHandler?.call(details);
        };
        addTearDown(() => FlutterError.onError = originalHandler);
        final container = ProviderContainer.test(
          overrides: [
            authProvider.overrideWith(SignedInAuthStub.new),
            appSettingsProvider.overrideWith(() => SettingsStub(scenario.language)),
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
              theme: scenario.dark ? AppTheme.dark() : AppTheme.light(),
              locale: Locale(scenario.language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: .linear(scenario.scale),
                  viewInsets: .only(bottom: scenario.keyboard),
                ),
                child: child!,
              ),
              home: home,
            ),
          ),
        );
        await tester.pumpUntilSettled();
        expect(
          tester.takeException(),
          isNull,
          reason: errors.map((details) => details.toString()).join('\n'),
        );
        if (screen == 'profile-edit') {
          await tester.scrollUntilVisible(
            find.byType(ElevatedButton),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(
            find.widgetWithText(
              ElevatedButton,
              scenario.language == 'th' ? 'แก้ไขโปรไฟล์' : 'Edit Profile',
            ),
          );
          await tester.pumpUntilSettled();
        }
        if (screen == 'admin' || screen == 'seller-dashboard') {
          final tabCount = screen == 'admin' ? 3 : 6;
          for (int index = 1; index < tabCount; index++) {
            final tab = find.byType(Tab).at(index);
            await tester.ensureVisible(tab);
            await tester.tap(tab);
            await tester.pumpUntilSettled();
            expect(
              tester.takeException(),
              isNull,
              reason: errors.map((details) => details.toString()).join('\n'),
            );
          }
        } else {
          final scrollables = find.byType(Scrollable);
          if (scrollables.evaluate().isNotEmpty) {
            for (int step = 0; step < 4; step++) {
              await tester.drag(scrollables.first, const Offset(0, -500));
              await tester.pumpUntilSettled();
              expect(
                tester.takeException(),
                isNull,
                reason: errors.map((details) => details.toString()).join('\n'),
              );
            }
          }
        }
      });
    }
  }
}
