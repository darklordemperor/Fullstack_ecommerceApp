import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';

/// One product or variant whose price or stock a file changes.
class ProductFileChange {
  const ProductFileChange({
    required this.name,
    required this.variantName,
    required this.oldPrice,
    required this.newPrice,
    required this.oldStock,
    required this.newStock,
  });

  factory ProductFileChange.fromJson(Map<String, dynamic> json) => ProductFileChange(
    name: json['name'] as String? ?? '',
    variantName: json['variant_name'] as String? ?? '',
    oldPrice: (json['old_price_satang'] as num? ?? 0) / 100,
    newPrice: (json['new_price_satang'] as num? ?? 0) / 100,
    oldStock: (json['old_stock'] as num? ?? 0).toInt(),
    newStock: (json['new_stock'] as num? ?? 0).toInt(),
  );

  final String name;
  final String variantName;
  final double oldPrice;
  final double newPrice;
  final int oldStock;
  final int newStock;

  String get label => variantName.isEmpty ? name : '$name ($variantName)';
}

/// What an edited file would change ([checkedOnly]) or has changed.
class ProductUpdateResult {
  const ProductUpdateResult({
    required this.checkedOnly,
    required this.updated,
    required this.changes,
    required this.errors,
  });

  factory ProductUpdateResult.fromJson(Map<String, dynamic> json) => ProductUpdateResult(
    checkedOnly: json['dry_run'] as bool? ?? false,
    updated: (json['updated'] as num? ?? 0).toInt(),
    changes: [
      for (final change in json['changes'] as List<dynamic>? ?? const <dynamic>[])
        .fromJson(.from(change as Map)),
    ],
    errors: [
      for (final error in json['errors'] as List<dynamic>? ?? const <dynamic>[])
        .fromJson(.from(error as Map)),
    ],
  );

  final bool checkedOnly;
  final int updated;
  final List<ProductFileChange> changes;
  final List<ProductImportError> errors;

  /// How many lines were refused; a line can have several refused cells.
  int get refusedRows => {for (final error in errors) error.row}.length;
}
