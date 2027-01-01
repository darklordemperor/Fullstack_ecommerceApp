import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('login redirect keeps the requested product deep link', () {
    expect(loginLocationFor('/products/p1'), '/login?next=%2Fproducts%2Fp1');
  });

  test('register redirect keeps the requested product deep link', () {
    expect(registerLocationFor('/products/p1'), '/register?next=%2Fproducts%2Fp1');
  });

  test('post login target only accepts internal app paths', () {
    expect(postLoginLocation('/products/p1'), '/products/p1');
    expect(postLoginLocation('https://example.com/products/p1'), '/home');
    expect(postLoginLocation('//example.com/products/p1'), '/home');
    expect(postLoginLocation('/login'), '/home');
  });

  test('product and seller detail paths are public marketplace links', () {
    expect(isPublicMarketplaceLocation('/products/p1'), isTrue);
    expect(isPublicMarketplaceLocation('/sellers/shop-name-a1b2c3d4?utm_source=share'), isTrue);
    expect(isPublicMarketplaceLocation('/wishlists/abc'), isTrue);
    expect(isPublicMarketplaceLocation('/wishlist'), isFalse);
    expect(isPublicMarketplaceLocation('/products'), isFalse);
    expect(isPublicMarketplaceLocation('/seller'), isFalse);
    expect(isPublicMarketplaceLocation('/orders/o1'), isFalse);
  });

  test('password recovery is open to signed-out users; verification is not', () {
    expect(isSignedOutLocation('/login'), isTrue);
    expect(isSignedOutLocation('/register'), isTrue);
    expect(isSignedOutLocation(const ForgotPasswordRoute().location), isTrue);
    expect(isSignedOutLocation(const VerifyEmailRoute().location), isFalse);
    expect(isSignedOutLocation(const ChangePasswordRoute().location), isFalse);
    expect(
      const ForgotPasswordRoute(email: 'ada@example.com').location,
      '/forgot-password?email=ada%40example.com',
    );
  });

  test('the privacy policy is public; privacy settings are not', () {
    expect(isPublicDocumentLocation(const PrivacyPolicyRoute().location), isTrue);
    expect(isPublicDocumentLocation(const PrivacySettingsRoute().location), isFalse);
    expect(
      isSignedOutLocation(const PrivacyPolicyRoute().location),
      isFalse,
      reason: 'signed-in users must not be sent home from the policy',
    );
  });

  test('order routes keep list and detail locations aligned', () {
    expect(const OrdersRoute().location, '/orders');
    expect(const OrderDetailRoute(id: 'order-1').location, '/orders/order-1');
  });
  test('typed shell routes keep the original paths and query names', () {
    expect(const HomeRoute().location, '/home');
    expect(const LoginRoute().location, '/login');
    expect(const SplashRoute(next: '/cart').location, '/splash?next=%2Fcart');
    expect(const SellerProductFormRoute(id: 'p1').location, '/seller/product?id=p1');
    expect(
      const CheckoutRoute(productId: 'p1', variantId: 'v1', quantity: 2).location,
      '/checkout?productId=p1&variantId=v1&quantity=2',
    );
    expect(const CheckoutRoute(cartLineIds: 'a,b').location, '/checkout?cartLineIds=a%2Cb');
  });

  test('sign-in pages carry only a safe next target', () {
    expect(carriedNext('/products/p1'), '/products/p1');
    expect(carriedNext('/home'), isNull);
    expect(carriedNext('https://example.com'), isNull);
    expect(loginLocationFor('/home'), '/login');
  });
}
