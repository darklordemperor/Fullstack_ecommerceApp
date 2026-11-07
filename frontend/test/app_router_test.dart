import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('login redirect keeps the requested product deep link', () {
    expect(
      loginLocationFor('/products/p1'),
      '/login?next=%2Fproducts%2Fp1',
    );
  });

  test('register redirect keeps the requested product deep link', () {
    expect(
      registerLocationFor('/products/p1'),
      '/register?next=%2Fproducts%2Fp1',
    );
  });

  test('post login target only accepts internal app paths', () {
    expect(postLoginLocation('/products/p1'), '/products/p1');
    expect(postLoginLocation('https://example.com/products/p1'), '/home');
    expect(postLoginLocation('//example.com/products/p1'), '/home');
    expect(postLoginLocation('/login'), '/home');
  });

  test('product and seller detail paths are public marketplace links', () {
    expect(isPublicMarketplaceLocation('/products/p1'), isTrue);
    expect(
      isPublicMarketplaceLocation(
        '/sellers/shop-name-a1b2c3d4?utm_source=share',
      ),
      isTrue,
    );
    expect(isPublicMarketplaceLocation('/products'), isFalse);
    expect(isPublicMarketplaceLocation('/seller'), isFalse);
    expect(isPublicMarketplaceLocation('/orders/o1'), isFalse);
  });

  test('order routes keep list and detail locations aligned', () {
    expect(const OrdersRoute().location, '/orders');
    expect(const OrderDetailRoute(id: 'order-1').location, '/orders/order-1');
  });
}
