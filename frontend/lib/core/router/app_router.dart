import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/login_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/register_screen.dart';
import 'package:ecommerce_frontend/features/cart/presentation/screens/cart_screen.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/screens/checkout_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/refund_requests_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/support_screen.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/wishlist_screen.dart';
import 'package:ecommerce_frontend/features/home/presentation/screens/home_screen.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/seller_apply_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_product_form_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_profile_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [TelemetryNavigatorObserver()],
    initialLocation: '/splash',
    refreshListenable: RouterRefresh(ref),
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loggedIn = auth.isLoggedIn;
      final splashRoute = state.matchedLocation == '/splash';
      // Public pages open with or without a session: shared marketplace
      // links and the privacy policy (linked from registration).
      final publicMarketplace = isPublicMarketplaceLocation(state.matchedLocation) ||
          isPublicDocumentLocation(state.matchedLocation);
      final authRoute = isSignedOutLocation(state.matchedLocation);
      final adminRoute = state.matchedLocation == '/admin';
      final adminOnly = auth.user?.isAdmin == true;
      if (!auth.bootstrapped) {
        if (splashRoute || publicMarketplace) return null;
        return Uri(
          path: '/splash',
          queryParameters: {'next': postLoginLocation(state.uri.toString())},
        ).toString();
      }
      if (splashRoute) {
        final next = postLoginLocation(state.uri.queryParameters['next']);
        if (!loggedIn) return loginLocationFor(next);
        if (adminOnly && !isPublicMarketplaceLocation(next)) return '/admin';
        return next;
      }
      if (!loggedIn && !authRoute && !publicMarketplace) {
        return loginLocationFor(state.uri.toString());
      }
      if (loggedIn && authRoute) return adminOnly ? '/admin' : '/home';
      if (adminRoute && !adminOnly) {
        return '/home';
      }
      if (adminOnly && !adminRoute && !publicMarketplace) {
        return '/admin';
      }
      return null;
    },
    routes: [
      ...$appRoutes,
      GoRoute(
        name: 'splash',
        path: '/splash',
        builder: (_, __) => const _SplashScreen(),
      ),
      GoRoute(
        name: 'login',
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        name: 'register',
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        name: 'home',
        path: '/home',
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        name: 'admin',
        path: '/admin',
        builder: (_, __) => const AdminDashboardScreen(),
      ),
      GoRoute(
        name: 'cart',
        path: '/cart',
        builder: (_, __) => const CartScreen(),
      ),
      GoRoute(
        name: 'wishlist',
        path: '/wishlist',
        builder: (_, __) => const WishlistScreen(),
      ),
      GoRoute(
        name: 'notifications',
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        name: 'support',
        path: '/support',
        builder: (_, __) => const SupportScreen(),
      ),
      GoRoute(
        name: 'refund_requests',
        path: '/refund-requests',
        builder: (_, __) => const RefundRequestsScreen(),
      ),
      GoRoute(
        name: 'checkout',
        path: '/checkout',
        builder: (_, s) => CheckoutScreen(
          productId: s.uri.queryParameters['productId'],
          variantId: s.uri.queryParameters['variantId'],
          quantity: int.tryParse(s.uri.queryParameters['quantity'] ?? ''),
          selectedLineIds: (s.uri.queryParameters['cartLineIds'] ?? '')
              .split(',')
              .where((id) => id.isNotEmpty)
              .toList(),
        ),
      ),
      GoRoute(
        name: 'profile',
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        name: 'seller_apply',
        path: '/seller-apply',
        builder: (_, __) => const SellerApplyScreen(),
      ),
      GoRoute(
        name: 'seller',
        path: '/seller',
        builder: (_, __) => const SellerDashboardScreen(),
      ),
      GoRoute(
        name: 'seller_product',
        path: '/seller/product',
        builder: (_, s) => SellerProductFormScreen(productId: s.uri.queryParameters['id']),
      ),
      GoRoute(
        name: 'seller_profile',
        path: '/seller/profile',
        builder: (_, __) => const SellerProfileEditorScreen(),
      ),
    ],
  );
}

/// Pages for signed-out users: reachable without a session, and signed-in
/// users are sent home from them. Password recovery belongs here because the
/// user cannot sign in yet.
bool isSignedOutLocation(String matchedLocation) {
  return matchedLocation == '/login' ||
      matchedLocation == '/register' ||
      matchedLocation == forgotPasswordPath;
}

/// Documents anyone may read, signed in or not.
bool isPublicDocumentLocation(String matchedLocation) => matchedLocation == privacyPolicyPath;

bool isPublicMarketplaceLocation(String location) {
  final uri = Uri.tryParse(location);
  if (uri == null) return false;
  final segments = uri.pathSegments;
  return segments.length == 2 &&
      (segments.first == 'products' || segments.first == 'sellers') &&
      segments.last.isNotEmpty;
}

String loginLocationFor(String requestedLocation) {
  final target = postLoginLocation(requestedLocation);
  if (target == '/home') return '/login';
  return Uri(path: '/login', queryParameters: {'next': target}).toString();
}

String registerLocationFor(String? requestedLocation) {
  final target = postLoginLocation(requestedLocation);
  if (target == '/home') return '/register';
  return Uri(path: '/register', queryParameters: {'next': target}).toString();
}

String postLoginLocation(String? requestedLocation) {
  if (requestedLocation == null || requestedLocation.isEmpty) return '/home';
  final uri = Uri.tryParse(requestedLocation);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return '/home';
  if (!requestedLocation.startsWith('/') || requestedLocation.startsWith('//')) {
    return '/home';
  }
  if (requestedLocation == '/login' ||
      requestedLocation == '/register' ||
      requestedLocation == '/splash') {
    return '/home';
  }
  return requestedLocation;
}

class RouterRefresh extends ChangeNotifier {
  RouterRefresh(Ref ref) {
    ref.listen(authProvider, (_, __) => notifyListeners());
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
