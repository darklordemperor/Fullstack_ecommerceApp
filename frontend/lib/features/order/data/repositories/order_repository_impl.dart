import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<OrderModel>> list() async {
    final response = await _dio.get<dynamic>('/orders');
    final data = apiPayload<List<dynamic>?>(response) ?? const [];
    return data
        .map(
          (item) => OrderModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<OrderModel> detail(String id) async {
    final response = await _dio.get<dynamic>('/orders/$id');
    return OrderModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async {
    final response = await _dio.get<dynamic>('/orders/$orderId/checkout-status');
    return CheckoutInventoryStatus.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<PaymentSession> retryPayment(String orderId) async {
    final response = await _dio.post<dynamic>('/orders/$orderId/payment');
    final data = apiPayload<Map<String, dynamic>>(response);
    return PaymentSession.fromJson(Map<String, dynamic>.from(data['payment'] as Map));
  }

  @override
  Future<List<String>> cancel(String orderId) async {
    final response = await _dio.post<dynamic>('/orders/$orderId/cancel');
    final data = apiPayload<Map<String, dynamic>>(response);
    return (data['cancelled_order_ids'] as List<dynamic>? ?? const [])
        .map((id) => id.toString())
        .toList(growable: false);
  }
}
