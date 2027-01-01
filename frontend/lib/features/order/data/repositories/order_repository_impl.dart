import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/byte_download.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/checkout_inventory_status.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/repositories/order_repository.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<PagedList<OrderModel>> list({
    int page = 1,
    OrderFilter filter = const OrderFilter(),
  }) async {
    final response = await _dio.get<Object?>(
      '/orders',
      queryParameters: {
        ...listPageQuery(page, search: filter.search),
        if (filter.group.statuses.isNotEmpty) 'status': filter.group.statuses.join(','),
        ...ApiPaths.cards,
      },
    );
    return apiPagedList(response, OrderModel.fromJson);
  }

  @override
  Future<OrderModel> detail(String id) async {
    final response = await _dio.get<Object?>('/orders/$id');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> changeAddress(String orderId, String addressId) =>
      _dio.put<Object?>('/orders/$orderId/shipping-address', data: {'address_id': addressId});

  @override
  Future<void> confirmReceived(String orderId) => _dio.post<Object?>('/orders/$orderId/received');

  @override
  Future<CheckoutInventoryStatus> checkoutStatus(String orderId) async {
    final response = await _dio.get<Object?>('/orders/$orderId/checkout-status');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PaymentSession> retryPayment(String orderId) async {
    final response = await _dio.post<Object?>('/orders/$orderId/payment');
    final data = apiPayload<Map<String, dynamic>>(response);
    return .fromJson(.from(data['payment'] as Map));
  }

  @override
  Future<List<String>> cancel(String orderId, {OrderCancelReason? reason}) async {
    final response = await _dio.post<Object?>(
      '/orders/$orderId/cancel',
      data: {'reason': ?reason?.wireName},
    );
    final data = apiPayload<Map<String, dynamic>>(response);
    return (data['cancelled_order_ids'] as List<dynamic>? ?? const [])
        .map((id) => id.toString())
        .toList(growable: false);
  }

  @override
  Future<Uint8List> receipt(String orderId, {required String language}) =>
      downloadBytes(_dio, '/orders/$orderId/receipt', query: {'lang': language});
}
