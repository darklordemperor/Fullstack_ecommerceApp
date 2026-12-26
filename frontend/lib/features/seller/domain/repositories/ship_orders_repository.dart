import 'dart:typed_data';

import 'package:ecommerce_frontend/features/seller/domain/entities/order_shipping.dart';

/// Domain contract for shipping many orders at once.
abstract interface class ShipOrdersRepository {
  /// The paid orders that wait for a parcel, oldest first.
  Future<List<OrderToShip>> waiting();

  /// The same orders as a CSV file to fill in.
  Future<Uint8List> download();

  /// Ships the orders of the filled-in [csv]; with [checkOnly] nothing changes.
  Future<ShipOrdersResult> sendFile(String csv, {required bool checkOnly});

  /// Ships the orders of [parcels]; with [checkOnly] nothing changes.
  Future<ShipOrdersResult> sendParcels(List<ShipParcel> parcels, {required bool checkOnly});
}
