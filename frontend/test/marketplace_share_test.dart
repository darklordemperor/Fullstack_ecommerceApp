import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds encoded canonical product and seller share links', () {
    final links = MarketplaceLinkBuilder(Uri.parse('https://shop.example.test'));

    expect(
      links.product('product/with spaces').toString(),
      'https://shop.example.test/products/product%2Fwith%20spaces'
      '?utm_source=app_share&utm_medium=share',
    );
    expect(
      links.seller('thai shop').toString(),
      'https://shop.example.test/sellers/thai%20shop'
      '?utm_source=app_share&utm_medium=share',
    );
  });

  test('deep-link telemetry keeps campaign source and target', () {
    final parameters = MarketplaceRouteTelemetry.parameters(
      Uri.parse(
        'https://shop.example/products/p1'
        '?utm_source=app_share&utm_medium=share',
      ),
      resource: 'product',
      id: 'p1',
    );

    expect(parameters, {
      'resource': 'product',
      'resource_id': 'p1',
      'source': 'app_share',
      'medium': 'share',
    });
  });

  test('ordinary in-app route does not emit deep-link attribution', () {
    expect(
      MarketplaceRouteTelemetry.parameters(
        Uri.parse('/products/p1'),
        resource: 'product',
        id: 'p1',
      ),
      isNull,
    );
  });

  test('rejects a base URL containing a deployment path', () {
    expect(
      () => MarketplaceLinkBuilder(
        Uri.parse('https://shop.example.test/store'),
      ),
      throwsArgumentError,
    );
  });
}
