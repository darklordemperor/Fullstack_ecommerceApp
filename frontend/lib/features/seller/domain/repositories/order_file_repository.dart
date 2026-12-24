import 'dart:typed_data';

/// Domain contract for the files a shop makes from its orders.
abstract interface class OrderFileRepository {
  /// The orders placed from [from] to [to], both `YYYY-MM-DD` and included,
  /// as CSV.
  Future<Uint8List> orders({required String from, required String to});

  /// The PDF sheet for one order's parcel; [language] is `en` or `th`.
  Future<Uint8List> packingSlip(String orderId, {required String language});
}
