import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/byte_download.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/order_shipping.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/ship_orders_repository.dart';

/// Dio-backed implementation of [ShipOrdersRepository].
class ShipOrdersRepositoryImpl implements ShipOrdersRepository {
  ShipOrdersRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<OrderToShip>> waiting() async {
    final response = await _dio.get<Object?>('/seller/orders/to-ship');
    return [
      for (final order in apiPayload<List<dynamic>>(response)) .fromJson(.from(order as Map)),
    ];
  }

  @override
  Future<Uint8List> download() => downloadBytes(_dio, '/seller/orders/ship-file');

  @override
  Future<ShipOrdersResult> sendFile(String csv, {required bool checkOnly}) =>
      _send({'csv': csv, 'dry_run': checkOnly});

  @override
  Future<ShipOrdersResult> sendParcels(List<ShipParcel> parcels, {required bool checkOnly}) =>
      _send({
        'orders': [for (final parcel in parcels) parcel.toJson()],
        'dry_run': checkOnly,
      });

  Future<ShipOrdersResult> _send(Map<String, dynamic> body) async {
    final response = await _dio.post<Object?>('/seller/orders/ship', data: body);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
