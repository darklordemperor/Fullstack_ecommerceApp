import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<PagedList<OrderModel>> list({int page = 1}) async {
    final response = await _dio.get<Object?>('/orders', queryParameters: listPageQuery(page));
    return apiPagedList(response, OrderModel.fromJson);
  }

  @override
  Future<OrderModel> detail(String id) async {
    final response = await _dio.get<Object?>('/orders/$id');
    return OrderModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async {
    final response = await _dio.get<Object?>('/orders/$orderId/checkout-status');
    return CheckoutInventoryStatus.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PaymentSession> retryPayment(String orderId) async {
    final response = await _dio.post<Object?>('/orders/$orderId/payment');
    final data = apiPayload<Map<String, dynamic>>(response);
    return PaymentSession.fromJson(Map<String, dynamic>.from(data['payment'] as Map));
  }

  @override
  Future<List<String>> cancel(String orderId) async {
    final response = await _dio.post<Object?>('/orders/$orderId/cancel');
    final data = apiPayload<Map<String, dynamic>>(response);
    return (data['cancelled_order_ids'] as List<dynamic>? ?? const [])
        .map((id) => id.toString())
        .toList(growable: false);
  }

  @override
  Future<Uint8List> receipt(String orderId, {required String language}) async {
    try {
      final response = await _dio.get<List<int>>(
        '/orders/$orderId/receipt',
        queryParameters: {'lang': language},
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    } on DioException catch (error) {
      // A refusal arrives as bytes too; decode the JSON error envelope so
      // its code (receipt_unavailable) reaches the shared error messages.
      if (error.response case final response? when response.data is List<int>) {
        response.data = _jsonOrBytes(response.data as List<int>);
      }
      rethrow;
    }
  }
}

/// The JSON a byte response carries, or the bytes themselves when it is not JSON.
Object? _jsonOrBytes(List<int> bytes) {
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return bytes;
  }
}
