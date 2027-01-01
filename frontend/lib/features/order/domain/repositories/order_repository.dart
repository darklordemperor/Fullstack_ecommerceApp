import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';

abstract interface class OrderRepository {
  /// One page (1-based) of the customer's orders, newest first.
  Future<PagedList<OrderModel>> list({int page = 1, OrderFilter filter = const OrderFilter()});
  Future<OrderModel> detail(String id);
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId);

  /// Sends the order to another entry of the address book, until the shop
  /// starts packing it.
  Future<void> changeAddress(String orderId, String addressId);

  /// Says that a shipped order arrived; it is delivered from then on.
  Future<void> confirmReceived(String orderId);

  /// The payment session of the unpaid checkout that created [orderId]; it
  /// pays every order of that checkout.
  Future<PaymentSession> retryPayment(String orderId);

  /// Cancels the unpaid checkout that created [orderId] and returns the IDs
  /// of every order it cancelled.
  Future<List<String>> cancel(String orderId, {OrderCancelReason? reason});

  /// The PDF receipt of a paid order, with labels in [language] (en or th).
  Future<Uint8List> receipt(String orderId, {required String language});
}
