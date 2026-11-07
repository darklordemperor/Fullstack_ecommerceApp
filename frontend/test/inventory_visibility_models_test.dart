import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses the customer-safe checkout inventory projection', () {
    final status = CheckoutInventoryStatus.fromJson({
      'checkout_id': 'checkout-1',
      'order_id': 'order-1',
      'payment_status': 'pending',
      'reservation_status': 'reserved',
      'expires_at': '2026-11-06T08:00:00Z',
      'updated_at': '2026-11-06T07:55:00Z',
      'reservations': [
        {
          'product_id': 'product-1',
          'product_name': 'Keyboard',
          'variant_id': 'blue',
          'quantity': 2,
          'status': 'reserved',
        },
      ],
    });

    expect(status.orderId, 'order-1');
    expect(status.reservationStatus, 'reserved');
    expect(status.reservations.single.productName, 'Keyboard');
    expect(status.reservations.single.quantity, 2);
  });

  test('parses a bounded seller inventory movement page', () {
    final page = InventoryMovementPage.fromJson({
      'items': [
        {
          'id': 'movement-1',
          'checkout_id': 'checkout-1',
          'product_id': 'product-1',
          'product_name': 'Keyboard',
          'quantity': 2,
          'delta': -2,
          'type': 'reserved',
          'reason': 'checkout_started',
          'created_at': '2026-11-06T07:55:00Z',
        },
      ],
      'meta': {
        'page': 1,
        'limit': 50,
        'total': 1,
        'total_pages': 1,
      },
    });

    expect(page.items.single.delta, -2);
    expect(page.items.single.type, 'reserved');
    expect(page.limit, 50);
    expect(page.total, 1);
  });
}
