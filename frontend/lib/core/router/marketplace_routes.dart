import 'dart:async';

import 'package:ecommerce_frontend/core/router/main_navigation_shell.dart';
import 'package:ecommerce_frontend/core/router/tab_reselect.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/address/presentation/screens/address_book_screen.dart';
import 'package:ecommerce_frontend/features/address/presentation/screens/address_form_screen.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/change_email_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/delete_account_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/login_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/register_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/signed_in_devices_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:ecommerce_frontend/features/bundle/presentation/screens/seller_bundles_screen.dart';
import 'package:ecommerce_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/chat_screen.dart';
import 'package:ecommerce_frontend/features/chat/presentation/screens/conversations_screen.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/refund_requests_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/shared_wishlist_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/support_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/wishlist_screen.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/order_detail_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
import 'package:ecommerce_frontend/features/points/presentation/screens/points_screen.dart';
import 'package:ecommerce_frontend/features/privacy/presentation/screens/privacy_policy_screen.dart';
import 'package:ecommerce_frontend/features/privacy/presentation/screens/privacy_settings_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_compare_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/seller_apply_screen.dart';
import 'package:ecommerce_frontend/features/push/presentation/widgets/push_target_listener.dart';
import 'package:ecommerce_frontend/features/returns/presentation/screens/returns_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/change_products_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/following_sellers_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/product_import_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/product_update_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_product_form_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_profile_editor_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/ship_orders_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_news_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_sections_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_staff_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_work_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/stock_forecast_screen.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/screens/voucher_wallet_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'marketplace_routes.g.dart';

@TypedGoRoute<ProductDetailRoute>(path: '/products/:id')
class ProductDetailRoute extends GoRouteData with $ProductDetailRoute {
  const ProductDetailRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    MarketplaceRouteTelemetry.record(state.uri, resource: 'product', id: id);
    return ProductDetailScreen(id: id);
  }
}

@TypedGoRoute<SellerProfileRoute>(path: '/sellers/:seller')
class SellerProfileRoute extends GoRouteData with $SellerProfileRoute {
  const SellerProfileRoute({required this.seller});

  final String seller;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    MarketplaceRouteTelemetry.record(state.uri, resource: 'seller', id: seller);
    return SellerStorefrontScreen(sellerKey: seller);
  }
}

/// A wishlist somebody shared, for anyone with the link. Its code stays out of
/// telemetry: it is the key to the list.
@TypedGoRoute<SharedWishlistRoute>(path: '/wishlists/:code')
class SharedWishlistRoute extends GoRouteData with $SharedWishlistRoute {
  const SharedWishlistRoute({required this.code});

  final String code;

  @override
  Widget build(BuildContext context, GoRouterState state) => SharedWishlistScreen(code: code);
}

abstract final class MarketplaceRouteTelemetry {
  static Map<String, Object> parameters(Uri uri, {required String resource, required String id}) {
    final source = uri.queryParameters['utm_source'];
    if (source == null || source.isEmpty) return const {};
    return {
      'resource': resource,
      'resource_id': id,
      'source': source,
      'medium': ?uri.queryParameters['utm_medium'],
    };
  }

  static void record(Uri uri, {required String resource, required String id}) {
    final eventParameters = parameters(uri, resource: resource, id: id);
    if (eventParameters.isEmpty) return;
    unawaited(AnalyticsLog.event('marketplace_deep_link_open', parameters: eventParameters));
  }
}

@TypedGoRoute<FollowingSellersRoute>(path: '/following')
class FollowingSellersRoute extends GoRouteData with $FollowingSellersRoute {
  const FollowingSellersRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const FollowingSellersScreen();
  }
}

/// The customer's address book, with the create/edit form as a child route.
@TypedGoRoute<AddressBookRoute>(
  path: '/addresses',
  routes: [TypedGoRoute<AddressFormRoute>(path: 'form')],
)
class AddressBookRoute extends GoRouteData with $AddressBookRoute {
  const AddressBookRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AddressBookScreen();
  }
}

/// Creates an entry, or edits the entry with [id].
class AddressFormRoute extends GoRouteData with $AddressFormRoute {
  const AddressFormRoute({this.id});

  final String? id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return AddressFormScreen(addressId: id);
  }
}

/// Signed-out password recovery with an emailed code; reached from login.
/// Allowed without a session by the router redirect.
@TypedGoRoute<ForgotPasswordRoute>(path: forgotPasswordPath)
class ForgotPasswordRoute extends GoRouteData with $ForgotPasswordRoute {
  const ForgotPasswordRoute({this.email});

  /// Prefills the email typed on the login screen.
  final String? email;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return ForgotPasswordScreen(initialEmail: email ?? '');
  }
}

const forgotPasswordPath = '/forgot-password';

/// Signed-in email verification; reached from the profile and seller apply.
@TypedGoRoute<VerifyEmailRoute>(path: '/verify-email')
class VerifyEmailRoute extends GoRouteData with $VerifyEmailRoute {
  const VerifyEmailRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const VerifyEmailScreen();
  }
}

/// Signed-in customer account deletion; reached from the profile screen.
@TypedGoRoute<DeleteAccountRoute>(path: '/delete-account')
class DeleteAccountRoute extends GoRouteData with $DeleteAccountRoute {
  const DeleteAccountRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const DeleteAccountScreen();
  }
}

/// The privacy policy, readable with or without a session (registration links
/// here). The router lets both signed-in and signed-out users open it.
@TypedGoRoute<PrivacyPolicyRoute>(path: privacyPolicyPath)
class PrivacyPolicyRoute extends GoRouteData with $PrivacyPolicyRoute {
  const PrivacyPolicyRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const PrivacyPolicyScreen();
  }
}

const privacyPolicyPath = '/privacy-policy';

/// Signed-in privacy controls: consents and the personal-data download.
@TypedGoRoute<PrivacySettingsRoute>(path: '/privacy')
class PrivacySettingsRoute extends GoRouteData with $PrivacySettingsRoute {
  const PrivacySettingsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const PrivacySettingsScreen();
  }
}

/// Signed-in password change; reached from the profile screen.
@TypedGoRoute<ChangePasswordRoute>(path: '/change-password')
class ChangePasswordRoute extends GoRouteData with $ChangePasswordRoute {
  const ChangePasswordRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const ChangePasswordScreen();
  }
}

/// Signed-in email address change; reached from the profile screen.
@TypedGoRoute<ChangeEmailRoute>(path: '/change-email')
class ChangeEmailRoute extends GoRouteData with $ChangeEmailRoute {
  const ChangeEmailRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ChangeEmailScreen();
}

/// The products the customer chose to compare.
@TypedGoRoute<CompareRoute>(path: '/compare')
class CompareRoute extends GoRouteData with $CompareRoute {
  const CompareRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ProductCompareScreen();
}

/// The customer's saved vouchers.
@TypedGoRoute<VoucherWalletRoute>(path: '/vouchers')
class VoucherWalletRoute extends GoRouteData with $VoucherWalletRoute {
  const VoucherWalletRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const VoucherWalletScreen();
}

/// The customer's loyalty points.
@TypedGoRoute<PointsRoute>(path: '/points')
class PointsRoute extends GoRouteData with $PointsRoute {
  const PointsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const PointsScreen();
}

/// Where the account is signed in; reached from the profile screen.
@TypedGoRoute<SignedInDevicesRoute>(path: '/devices')
class SignedInDevicesRoute extends GoRouteData with $SignedInDevicesRoute {
  const SignedInDevicesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const SignedInDevicesScreen();
}

@TypedGoRoute<OrdersRoute>(
  path: '/orders',
  routes: [TypedGoRoute<OrderDetailRoute>(path: ':id')],
)
class OrdersRoute extends GoRouteData with $OrdersRoute {
  const OrdersRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const OrdersScreen();
  }
}

class OrderDetailRoute extends GoRouteData with $OrderDetailRoute {
  const OrderDetailRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return OrderDetailScreen(id: id);
  }
}

/// Shown while the session is restored. [next] is where to continue.
@TypedGoRoute<SplashRoute>(path: splashPath)
class SplashRoute extends GoRouteData with $SplashRoute {
  const SplashRoute({this.next});

  final String? next;

  @override
  Widget build(BuildContext context, GoRouterState state) => const AppSplashScreen();
}

const splashPath = '/splash';

/// Sign in; [next] is the page to open afterwards.
@TypedGoRoute<LoginRoute>(path: loginPath)
class LoginRoute extends GoRouteData with $LoginRoute {
  const LoginRoute({this.next});

  final String? next;

  @override
  Widget build(BuildContext context, GoRouterState state) => const LoginScreen();
}

const loginPath = '/login';

/// Registration; [next] is the page to open afterwards.
@TypedGoRoute<RegisterRoute>(path: registerPath)
class RegisterRoute extends GoRouteData with $RegisterRoute {
  const RegisterRoute({this.next});

  final String? next;

  @override
  Widget build(BuildContext context, GoRouterState state) => const RegisterScreen();
}

const registerPath = '/register';

/// The signed-in customer's five tabs. Each branch keeps its own navigator,
/// so switching tabs keeps the scroll position and state of the others.
/// Paths are the same as before the shell existed, so links keep working.
///
/// Every other page is a top-level route on the root navigator: pushed from
/// a tab it covers the bar, and popping it returns to that tab. Open a tab
/// from outside the shell with `go`, never `push`, which would stack a second
/// shell (and its navigator keys) on the root navigator.
@TypedStatefulShellRoute<MainShellRoute>(
  branches: [
    TypedStatefulShellBranch<HomeBranch>(routes: [TypedGoRoute<HomeRoute>(path: homePath)]),
    TypedStatefulShellBranch<WishlistBranch>(
      routes: [TypedGoRoute<WishlistRoute>(path: '/wishlist')],
    ),
    TypedStatefulShellBranch<CartBranch>(routes: [TypedGoRoute<CartRoute>(path: '/cart')]),
    TypedStatefulShellBranch<NotificationsBranch>(
      routes: [TypedGoRoute<NotificationsRoute>(path: '/notifications')],
    ),
    TypedStatefulShellBranch<AccountBranch>(routes: [TypedGoRoute<ProfileRoute>(path: '/profile')]),
  ],
)
class MainShellRoute extends StatefulShellRouteData {
  const MainShellRoute();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) {
    // Tapped push notifications open from here, below the router.
    return PushTargetListener(
      child: MainNavigationShell(
        currentIndex: navigationShell.currentIndex,
        // Tapping the open tab again returns it to its first page.
        onSelected: (index) =>
            navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
        child: navigationShell,
      ),
    );
  }
}

class HomeBranch extends StatefulShellBranchData {
  const HomeBranch();
}

class WishlistBranch extends StatefulShellBranchData {
  const WishlistBranch();
}

class CartBranch extends StatefulShellBranchData {
  const CartBranch();
}

class NotificationsBranch extends StatefulShellBranchData {
  const NotificationsBranch();
}

class AccountBranch extends StatefulShellBranchData {
  const AccountBranch();
}

class HomeRoute extends GoRouteData with $HomeRoute {
  const HomeRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ScrollToTopOnReselect(tab: 0, child: HomeScreen());
}

const homePath = '/home';

/// Wishlist tab, with the followed shops as its second tab.
class WishlistRoute extends GoRouteData with $WishlistRoute {
  const WishlistRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ScrollToTopOnReselect(tab: 1, child: WishlistScreen());
}

class CartRoute extends GoRouteData with $CartRoute {
  const CartRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ScrollToTopOnReselect(tab: 2, child: CartScreen());
}

class NotificationsRoute extends GoRouteData with $NotificationsRoute {
  const NotificationsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ScrollToTopOnReselect(
    tab: MainNavigationShell.notificationsTabIndex,
    child: NotificationsScreen(),
  );
}

/// Account tab: the profile plus the hub for orders, support, settings.
class ProfileRoute extends GoRouteData with $ProfileRoute {
  const ProfileRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ScrollToTopOnReselect(tab: MainNavigationShell.accountTabIndex, child: ProfileScreen());
}

@TypedGoRoute<AdminRoute>(path: adminPath)
class AdminRoute extends GoRouteData with $AdminRoute {
  const AdminRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const AdminDashboardScreen();
}

const adminPath = '/admin';

/// The customer's returns and exchanges, or with [seller] the shop's.
@TypedGoRoute<ReturnsRoute>(path: '/returns')
class ReturnsRoute extends GoRouteData with $ReturnsRoute {
  const ReturnsRoute({this.seller = false});

  final bool seller;

  @override
  Widget build(BuildContext context, GoRouterState state) => ReturnsScreen(seller: seller);
}

/// The user's chats with shops, or with [seller] the shop's chats with its
/// customers; one conversation is a child route.
@TypedGoRoute<ChatsRoute>(
  path: '/chats',
  routes: [TypedGoRoute<ChatRoute>(path: ':id')],
)
class ChatsRoute extends GoRouteData with $ChatsRoute {
  const ChatsRoute({this.seller = false});

  final bool seller;

  @override
  Widget build(BuildContext context, GoRouterState state) => ConversationsScreen(seller: seller);
}

class ChatRoute extends GoRouteData with $ChatRoute {
  const ChatRoute({required this.id, this.title = '', this.seller = false});

  final String id;

  /// The other party's name for the app bar.
  final String title;
  final bool seller;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ChatScreen(conversationId: id, title: title, seller: seller);
}

@TypedGoRoute<SupportRoute>(path: '/support')
class SupportRoute extends GoRouteData with $SupportRoute {
  const SupportRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const SupportScreen();
}

@TypedGoRoute<RefundRequestsRoute>(path: '/refund-requests')
class RefundRequestsRoute extends GoRouteData with $RefundRequestsRoute {
  const RefundRequestsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const RefundRequestsScreen();
}

/// Checkout of selected cart lines ([cartLineIds], comma-separated) or a
/// buy-now of one product ([productId], [variantId], [quantity]). The query
/// names are unchanged from the string routes so existing links still work.
@TypedGoRoute<CheckoutRoute>(path: '/checkout')
class CheckoutRoute extends GoRouteData with $CheckoutRoute {
  const CheckoutRoute({
    @TypedQueryParameter(name: 'productId') this.productId,
    @TypedQueryParameter(name: 'variantId') this.variantId,
    @TypedQueryParameter(name: 'quantity') this.quantity,
    @TypedQueryParameter(name: 'cartLineIds') this.cartLineIds,
  });

  final String? productId;
  final String? variantId;
  final int? quantity;
  final String? cartLineIds;

  List<String> get _selectedLineIds =>
      (cartLineIds ?? '').split(',').where((id) => id.isNotEmpty).toList();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return CheckoutScreen(
      productId: productId,
      variantId: variantId,
      quantity: quantity,
      selectedLineIds: _selectedLineIds,
    );
  }
}

@TypedGoRoute<SellerApplyRoute>(path: '/seller-apply')
class SellerApplyRoute extends GoRouteData with $SellerApplyRoute {
  const SellerApplyRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const SellerApplyScreen();
}

@TypedGoRoute<SellerDashboardRoute>(path: '/seller')
class SellerDashboardRoute extends GoRouteData with $SellerDashboardRoute {
  const SellerDashboardRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const SellerDashboardScreen();
}

/// Creates a product, or edits the product with [id].
@TypedGoRoute<SellerProductFormRoute>(path: '/seller/product')
class SellerProductFormRoute extends GoRouteData with $SellerProductFormRoute {
  const SellerProductFormRoute({this.id});

  final String? id;

  @override
  Widget build(BuildContext context, GoRouterState state) => SellerProductFormScreen(productId: id);
}

/// Adds many products from a CSV file.
@TypedGoRoute<ProductImportRoute>(path: '/seller/import')
class ProductImportRoute extends GoRouteData with $ProductImportRoute {
  const ProductImportRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ProductImportScreen();
}

/// Ships many orders at once.
@TypedGoRoute<ShipOrdersRoute>(path: '/seller/ship-orders')
class ShipOrdersRoute extends GoRouteData with $ShipOrdersRoute {
  const ShipOrdersRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ShipOrdersScreen();
}

/// What the shop should order again first.
@TypedGoRoute<StockForecastRoute>(path: '/seller/stock-forecast')
class StockForecastRoute extends GoRouteData with $StockForecastRoute {
  const StockForecastRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const StockForecastScreen();
}

/// Sells products together for less.
@TypedGoRoute<SellerBundlesRoute>(path: '/seller/bundles')
class SellerBundlesRoute extends GoRouteData with $SellerBundlesRoute {
  const SellerBundlesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const SellerBundlesScreen();
}

/// Arranges the top of the shop's page.
@TypedGoRoute<ShopSectionsRoute>(path: '/seller/shop-sections')
class ShopSectionsRoute extends GoRouteData with $ShopSectionsRoute {
  const ShopSectionsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ShopSectionsScreen();
}

/// Hides, shows or moves several of the shop's products at once.
@TypedGoRoute<ChangeProductsRoute>(path: '/seller/change-products')
class ChangeProductsRoute extends GoRouteData with $ChangeProductsRoute {
  const ChangeProductsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ChangeProductsScreen();
}

/// Tells the shop's followers something.
@TypedGoRoute<ShopNewsRoute>(path: '/seller/news')
class ShopNewsRoute extends GoRouteData with $ShopNewsRoute {
  const ShopNewsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ShopNewsScreen();
}

/// Changes prices and stock of many products from a CSV file.
@TypedGoRoute<ProductUpdateRoute>(path: '/seller/update-products')
class ProductUpdateRoute extends GoRouteData with $ProductUpdateRoute {
  const ProductUpdateRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ProductUpdateScreen();
}

@TypedGoRoute<SellerProfileEditorRoute>(path: '/seller/profile')
class SellerProfileEditorRoute extends GoRouteData with $SellerProfileEditorRoute {
  const SellerProfileEditorRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const SellerProfileEditorScreen();
}

/// The people who work for the seller's shop.
@TypedGoRoute<ShopStaffRoute>(path: '/seller/staff')
class ShopStaffRoute extends GoRouteData with $ShopStaffRoute {
  const ShopStaffRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ShopStaffScreen();
}

/// The shop the user works for, and invitations to one.
@TypedGoRoute<ShopWorkRoute>(path: '/shop-work')
class ShopWorkRoute extends GoRouteData with $ShopWorkRoute {
  const ShopWorkRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const ShopWorkScreen();
}

/// Neutral loading page while the session is restored.
class AppSplashScreen extends StatelessWidget {
  const AppSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
