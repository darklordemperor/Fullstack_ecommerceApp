/// One fact about a product, such as its material.
class ProductSpecification {
  const ProductSpecification(this.name, this.value);

  factory ProductSpecification.fromJson(Map<String, dynamic> json) =>
      ProductSpecification(json['name'] as String? ?? '', json['value'] as String? ?? '');

  static const maxCount = 20;
  static const maxNameLength = 40;
  static const maxValueLength = 120;

  final String name;
  final String value;

  Map<String, dynamic> toJson() => {'name': name, 'value': value};
}

/// The measurements of each size; the first column names it.
class SizeTableModel {
  const SizeTableModel({this.columns = const [], this.rows = const []});

  /// Reads one line per size under a line of titles, with cells parted by tabs
  /// (copied from a spreadsheet) or commas. Null when it is no table.
  static SizeTableModel? tryParse(String text) {
    final lines = [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty)
          [for (final cell in line.split(line.contains('\t') ? '\t' : ',')) cell.trim()],
    ];
    final columns = lines.firstOrNull;
    if (columns == null || lines.length < 2 || lines.length > maxRows + 1) return null;
    if (columns.length < 2 || columns.length > maxColumns || columns.contains('')) return null;
    for (final line in lines) {
      if (line.length != columns.length || line.firstOrNull == '') return null;
      if (line.any((cell) => cell.length > maxCellLength)) return null;
    }
    return SizeTableModel(columns: columns, rows: lines.sublist(1));
  }

  static SizeTableModel? fromJson(Object? json) => switch (json) {
    {'columns': final List<dynamic> columns, 'rows': final List<dynamic> rows} => SizeTableModel(
      columns: [for (final title in columns) '$title'],
      rows: [
        for (final row in rows)
          if (row is List) [for (final cell in row) '$cell'],
      ],
    ),
    _ => null,
  };

  static const maxColumns = 8;
  static const maxRows = 30;
  static const maxCellLength = 30;

  final List<String> columns;
  final List<List<String>> rows;

  /// The text [tryParse] reads.
  String get asText => [
    for (final line in [columns, ...rows])
      line.join(line.any((c) => c.contains(',')) ? '\t' : ', '),
  ].join('\n');

  Map<String, dynamic> toJson() => {'columns': columns, 'rows': rows};
}
