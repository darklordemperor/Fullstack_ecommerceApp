import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';

/// Domain contract for adding many products of the seller from a CSV file.
abstract interface class ProductImportRepository {
  /// Reads [csv]; with [checkOnly] nothing is stored.
  Future<ProductImportResult> send(String csv, {required bool checkOnly});
}
