import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/router/redirect_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const booting = RedirectSession(bootstrapped: false, signedIn: false, admin: false);
  const guest = RedirectSession(bootstrapped: true, signedIn: false, admin: false);
  const customer = RedirectSession(bootstrapped: true, signedIn: true, admin: false);
  const admin = RedirectSession(bootstrapped: true, signedIn: true, admin: true);

  final orders = const OrdersRoute().location;
  final cart = const CartRoute().location;
  final product = const ProductDetailRoute(id: 'p1').location;
  final shop = const SellerProfileRoute(seller: 'lamp-shop-a1b2c3d4').location;
  final home = const HomeRoute().location;
  final adminHome = const AdminRoute().location;
  final login = const LoginRoute().location;
  final register = const RegisterRoute().location;
  final forgot = const ForgotPasswordRoute().location;
  final privacy = const PrivacyPolicyRoute().location;
  final splashToOrders = SplashRoute(next: orders).location;
  final splashToProduct = SplashRoute(next: product).location;

  // Each page, what every kind of session gets: null stays, else the target.
  final matrix = <String, Map<RedirectSession, String?>>{
    splashToOrders: {
      booting: null,
      guest: LoginRoute(next: orders).location,
      customer: orders,
      admin: adminHome,
    },
    splashToProduct: {
      booting: null,
      guest: LoginRoute(next: product).location,
      customer: product,
      admin: product,
    },
    login: {
      booting: SplashRoute(next: home).location,
      guest: null,
      customer: home,
      admin: adminHome,
    },
    register: {
      booting: SplashRoute(next: home).location,
      guest: null,
      customer: home,
      admin: adminHome,
    },
    forgot: {
      booting: SplashRoute(next: forgot).location,
      guest: null,
      customer: home,
      admin: adminHome,
    },
    privacy: {booting: null, guest: null, customer: null, admin: null},
    product: {booting: null, guest: null, customer: null, admin: null},
    shop: {booting: null, guest: null, customer: null, admin: null},
    home: {
      booting: SplashRoute(next: home).location,
      guest: login,
      customer: null,
      admin: adminHome,
    },
    orders: {
      booting: SplashRoute(next: orders).location,
      guest: LoginRoute(next: orders).location,
      customer: null,
      admin: adminHome,
    },
    cart: {
      booting: SplashRoute(next: cart).location,
      guest: LoginRoute(next: cart).location,
      customer: null,
      admin: adminHome,
    },
    adminHome: {
      booting: SplashRoute(next: adminHome).location,
      guest: LoginRoute(next: adminHome).location,
      customer: home,
      admin: null,
    },
  };
  const names = {booting: 'booting', guest: 'guest', customer: 'customer', admin: 'admin'};

  for (final MapEntry(key: location, value: expectations) in matrix.entries) {
    for (final MapEntry(key: session, value: expected) in expectations.entries) {
      test(
        '${names[session] ?? 'someone'} opening $location goes to ${expected ?? 'the page itself'}',
        () {
          final uri = Uri.parse(location);
          expect(resolveRedirect(session, matchedLocation: uri.path, location: uri), expected);
        },
      );
    }
  }

  test('every page in the matrix is checked for every kind of session', () {
    for (final expectations in matrix.values) {
      expect(expectations.keys.toSet(), names.keys.toSet());
    }
  });

  test('a signed-out flag never grants admin pages', () {
    const staleAdmin = RedirectSession(bootstrapped: true, signedIn: false, admin: true);
    expect(
      resolveRedirect(staleAdmin, matchedLocation: adminHome, location: .parse(adminHome)),
      LoginRoute(next: adminHome).location,
    );
  });

  test('a foreign or protocol-relative next falls back to home', () {
    for (final next in ['https://evil.example/x', '//evil.example/x']) {
      final splash = Uri.parse(const SplashRoute().location)
          .replace(queryParameters: {'next': next});
      expect(
        resolveRedirect(customer, matchedLocation: splash.path, location: splash),
        home,
        reason: next,
      );
    }
  });
}
