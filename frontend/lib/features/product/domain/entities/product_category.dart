/// A category shoppers can filter by. [code] is what products store and never
/// changes; the names are what people read, and admins can change them.
class ProductCategory {
  const ProductCategory({required this.code, required this.nameEn, required this.nameTh});

  factory ProductCategory.fromJson(Map<String, dynamic> json) => ProductCategory(
    code: json['code'] as String? ?? '',
    nameEn: json['name_en'] as String? ?? '',
    nameTh: json['name_th'] as String? ?? '',
  );

  final String code;
  final String nameEn;
  final String nameTh;

  String name(String languageCode) => languageCode == 'th' ? nameTh : nameEn;

  /// Whether the name in either language contains [text] (lower case).
  bool matches(String text) =>
      nameEn.toLowerCase().contains(text) || nameTh.toLowerCase().contains(text);

  /// Shown until the shop's own list is loaded.
  static const initial = [
    ProductCategory(code: 'Electronics', nameEn: 'Electronics', nameTh: 'อิเล็กทรอนิกส์'),
    ProductCategory(code: 'Fashion', nameEn: 'Fashion', nameTh: 'แฟชั่น'),
    ProductCategory(code: 'Food', nameEn: 'Food', nameTh: 'อาหาร'),
    ProductCategory(code: 'Sports', nameEn: 'Sports', nameTh: 'กีฬา'),
    ProductCategory(code: 'Beauty', nameEn: 'Beauty', nameTh: 'ความงาม'),
  ];
}
