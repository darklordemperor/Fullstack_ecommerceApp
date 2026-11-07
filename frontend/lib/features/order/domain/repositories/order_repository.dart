import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';

abstract interface class OrderRepository {
  Future<List<OrderModel>> list();
  Future<OrderModel> detail(String id);
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId);
}
