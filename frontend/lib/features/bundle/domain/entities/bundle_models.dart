import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// Products a shop sells together for less, as its owner sees them.
final class SellerBundleModel {
  const SellerBundleModel({
    required this.id,
    required this.name,
    required this.discountPercent,
    required this.productIds,
    required this.products,
  });

  factory SellerBundleModel.fromJson(Map<String, dynamic> json) => SellerBundleModel(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    discountPercent: (json['discount_percent'] as num? ?? 0).toInt(),
    productIds: [...?(json['product_ids'] as List<dynamic>?)?.cast<String>()],
    products: _products(json),
  );

  static const minProducts = 2;
  static const maxProducts = 5;
  static const maxPercent = 90;
  static const maxNameLength = 60;
  static const maxPerShop = 20;

  final String id;
  final String name;
  final int discountPercent;
  final List<String> productIds;

  /// Those that still exist.
  final List<ProductModel> products;

  /// The names of its products.
  String get content => products.map((product) => product.name).join(' + ');

  /// A product was deleted since, so nobody can buy it any more.
  bool get isBroken => products.length < productIds.length;
}

/// A bundle a shopper can buy now.
final class BundleOfferModel {
  const BundleOfferModel({
    required this.id,
    required this.name,
    required this.discountPercent,
    required this.products,
    required this.regularSatang,
    required this.priceSatang,
    required this.hasOptions,
  });

  factory BundleOfferModel.fromJson(Map<String, dynamic> json) => BundleOfferModel(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    discountPercent: (json['discount_percent'] as num? ?? 0).toInt(),
    products: _products(json),
    regularSatang: (json['regular_satang'] as num? ?? 0).toInt(),
    priceSatang: (json['price_satang'] as num? ?? 0).toInt(),
    hasOptions: json['has_options'] as bool? ?? false,
  );

  final String id;
  final String name;
  final int discountPercent;
  final List<ProductModel> products;
  final int regularSatang;
  final int priceSatang;

  /// Some product has options to choose first; the prices are then the lowest.
  final bool hasOptions;
}

List<ProductModel> _products(Map<String, dynamic> json) => [
  for (final item in json['products'] as List<dynamic>? ?? const [])
    ProductModel.fromJson(.from(item as Map)),
];
