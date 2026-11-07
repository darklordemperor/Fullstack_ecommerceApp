import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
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
}
