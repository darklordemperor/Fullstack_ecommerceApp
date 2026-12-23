import 'dart:typed_data';

import 'package:ecommerce_frontend/features/seller/domain/entities/product_update.dart';

/// Domain contract for changing prices and stock of many products in a file.
abstract interface class ProductUpdateRepository {
  /// The shop's products as a CSV file to edit.
  Future<Uint8List> download();

  /// Reads the edited [csv]; with [checkOnly] nothing is stored.
  Future<ProductUpdateResult> send(String csv, {required bool checkOnly});
}
