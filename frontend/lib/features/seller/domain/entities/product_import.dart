/// A product read from a file. [row] is its line in the spreadsheet.
class ProductImportRow {
  const ProductImportRow({
    required this.row,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
  });

  factory ProductImportRow.fromJson(Map<String, dynamic> json) => ProductImportRow(
    row: (json['row'] as num? ?? 0).toInt(),
    name: json['name'] as String? ?? '',
    category: json['category'] as String? ?? '',
    price: (json['price_satang'] as num? ?? 0) / 100,
    stock: (json['stock'] as num? ?? 0).toInt(),
  );

  final int row;
  final String name;
  final String category;
  final double price;
  final int stock;
}

/// A cell the API refused, with the reason as [code].
class ProductImportError {
  const ProductImportError({
    required this.row,
    required this.column,
    required this.code,
    required this.value,
  });

  factory ProductImportError.fromJson(Map<String, dynamic> json) => ProductImportError(
    row: (json['row'] as num? ?? 0).toInt(),
    column: json['column'] as String? ?? '',
    code: json['code'] as String? ?? '',
    value: json['value'] as String? ?? '',
  );

  final int row;
  final String column;
  final String code;
  final String value;
}

/// What a file would add ([checkedOnly]) or has added to the shop.
class ProductImportResult {
  const ProductImportResult({
    required this.checkedOnly,
    required this.created,
    required this.products,
    required this.errors,
  });

  factory ProductImportResult.fromJson(Map<String, dynamic> json) => ProductImportResult(
    checkedOnly: json['dry_run'] as bool? ?? false,
    created: (json['created'] as num? ?? 0).toInt(),
    products: [
      for (final row in json['products'] as List<dynamic>? ?? const <dynamic>[])
        ProductImportRow.fromJson(.from(row as Map)),
    ],
    errors: [
      for (final error in json['errors'] as List<dynamic>? ?? const <dynamic>[])
        ProductImportError.fromJson(.from(error as Map)),
    ],
  );

  final bool checkedOnly;
  final int created;
  final List<ProductImportRow> products;
  final List<ProductImportError> errors;

  /// How many rows were refused; a row can have several refused cells.
  int get refusedRows => {for (final error in errors) error.row}.length;
}
