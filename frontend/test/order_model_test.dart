import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('order parses canonical satang and tracking fields', () {
    final order = OrderModel.fromJson({
      'id': '507f1f77bcf86cd799439011',
      'customer_name': 'Ada Lovelace',
      'items': [
        {
          'name': 'Keyboard',
          'quantity': 2,
          'price_satang': 125050,
          'image': '',
        },
      ],
      'total_satang': 250100,
      'status': 'shipped',
      'payment_status': 'paid',
      'delivery_address': 'Bangkok',
      'shipping_method': 'standard',
      'tracking_carrier': 'Thailand Post',
      'tracking_number': 'TH123',
      'created_at': '2026-07-23T08:00:00Z',
    });

    expect(order.totalBaht, 2501);
    expect(order.items.single.priceSatang, 125050);
    expect(order.trackingNumber, 'TH123');
    expect(order.status, 'shipped');
    expect(order.shortId, '99439011');
  });

  test('short order IDs remain safe for display', () {
    final order = OrderModel.fromJson({
      'id': 'o1',
      'items': const <dynamic>[],
      'created_at': '2026-07-23T08:00:00Z',
    });

    expect(order.shortId, 'o1');
  });

  test('order supports legacy decimal money during migration', () {
    final order = OrderModel.fromJson({
      'id': '507f1f77bcf86cd799439011',
      'items': const <dynamic>[],
      'total': 19.99,
      'created_at': '2026-07-23T08:00:00Z',
    });

    expect(order.totalSatang, 1999);
  });

  test('order parses variant identity and coupon discount totals', () {
    final order = OrderModel.fromJson({
      'id': '507f1f77bcf86cd799439011',
      'items': [
        {
          'name': 'T-shirt',
          'variant_name': 'Large / Black',
          'variant_sku': 'SHIRT-L-BLK',
          'quantity': 1,
          'price_satang': 59000,
          'image': '',
        },
      ],
      'subtotal_satang': 59000,
      'discount_satang': 5900,
      'coupon_code': 'SAVE10',
      'total_satang': 53100,
      'created_at': '2026-07-23T08:00:00Z',
    });

    expect(order.items.single.variantSku, 'SHIRT-L-BLK');
    expect(order.discountSatang, 5900);
    expect(order.couponCode, 'SAVE10');
    expect(order.totalBaht, 531);
  });
}
