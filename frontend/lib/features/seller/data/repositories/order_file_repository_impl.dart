import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/byte_download.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/order_file_repository.dart';

/// Dio-backed implementation of [OrderFileRepository].
class OrderFileRepositoryImpl implements OrderFileRepository {
  OrderFileRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Uint8List> orders({required String from, required String to}) =>
      downloadBytes(_dio, '/seller/orders/export', query: {'from': from, 'to': to});

  @override
  Future<Uint8List> packingSlip(String orderId, {required String language}) =>
      downloadBytes(_dio, '/seller/orders/$orderId/packing-slip', query: {'lang': language});
}
