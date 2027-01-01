import 'package:ecommerce_frontend/features/product/domain/entities/flash_sale_offer.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_details.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';

class ProductModel {
  const ProductModel({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.category,
    required this.images,
    this.variants = const <ProductVariantModel>[],
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.wishlistCount = 0,
    this.uniqueViewCount = 0,
    this.flashSale,
    this.hidden = false,
    this.publishAt,
    this.quantityDiscount,
    this.specifications = const [],
    this.sizeTable,
  });

  final String id;
  final String sellerId;
  final String sellerName;
  final String name;
  final String description;
  final double price;
  final int stock;
  final String category;
  final List<String> images;
  final List<ProductVariantModel> variants;
  final double ratingAverage;
  final int ratingCount;
  final int wishlistCount;
  final int uniqueViewCount;

  /// The running flash sale; null when the product sells at its price.
  final FlashSaleOffer? flashSale;

  /// Taken off the shop by its seller; only they and admins see it.
  final bool hidden;

  /// When a hidden product goes on sale by itself; null when nothing is planned.
  final DateTime? publishAt;

  /// Off every unit when enough are bought; a flash sale replaces it.
  final QuantityDiscount? quantityDiscount;

  final List<ProductSpecification> specifications;
  final SizeTableModel? sizeTable;

  /// What the shop says about [name], whatever its case; null when nothing.
  String? specification(String name) {
    for (final item in specifications) {
      if (item.name.toLowerCase() == name.toLowerCase()) return item.value;
    }
    return null;
  }

  /// What one unit costs now: the variant's or the product's price, with
  /// the flash sale or, for enough units, the quantity discount applied.
  double priceNow([ProductVariantModel? variant, int quantity = 1]) {
    final regular = variant?.price ?? price;
    return switch ((flashSale, quantityDiscount)) {
      (final sale?, _) => sale.priceFor(regular),
      (null, final discount?) when quantity >= discount.minQuantity => discount.priceFor(regular),
      _ => regular,
    };
  }

  String get mainImage => images.firstOrNull ?? 'https://picsum.photos/seed/$id/600';

  /// The photo of [variant], or the product's first one.
  String imageOf(ProductVariantModel? variant) => variant?.image ?? mainImage;

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
    id: json['id'] as String? ?? '',
    sellerId: json['seller_id'] as String? ?? '',
    sellerName: json['seller_name'] as String? ?? '',
    name: json['name'] as String? ?? '',
    description: json['description'] as String? ?? '',
    price: switch (json['price_satang']) {
      final num satang => satang.toDouble() / 100,
      _ => (json['price'] as num? ?? 0).toDouble(),
    },
    stock: (json['stock'] as num? ?? 0).toInt(),
    category: json['category'] as String? ?? '',
    images: (json['images'] as List<dynamic>? ?? const [])
        .map((image) => image.toString())
        .where((image) => image.isNotEmpty)
        .toList(),
    variants: (json['variants'] as List<dynamic>? ?? const <dynamic>[])
        .map((variant) => ProductVariantModel.fromJson(.from(variant as Map)))
        .toList(growable: false),
    ratingAverage: (json['rating_average'] as num? ?? 0).toDouble(),
    ratingCount: (json['rating_count'] as num? ?? 0).toInt(),
    wishlistCount: (json['wishlist_count'] as num? ?? 0).toInt(),
    uniqueViewCount: (json['unique_view_count'] as num? ?? 0).toInt(),
    flashSale: .fromJson(json['flash_sale']),
    hidden: json['hidden'] as bool? ?? false,
    publishAt: .tryParse(json['publish_at'] as String? ?? '')?.toLocal(),
    quantityDiscount: .fromJson(json['quantity_discount']),
    specifications: [
      for (final item in json['specifications'] as List<dynamic>? ?? const [])
        .fromJson(.from(item as Map)),
    ],
    sizeTable: .fromJson(json['size_table']),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'stock': stock,
    'category': category,
    'images': images,
    'variants': variants.map((variant) => variant.toJson()).toList(),
  };
}

class ProductVariantModel {
  const ProductVariantModel({
    required this.id,
    required this.sku,
    required this.name,
    required this.options,
    required this.price,
    required this.stock,
    required this.active,
    this.image,
  });

  final String id;
  final String sku;
  final String name;
  final Map<String, String> options;
  final double price;
  final int stock;
  final bool active;

  /// The one of the product's photos that shows this variant.
  final String? image;

  bool get isAvailable => active && stock > 0;

  factory ProductVariantModel.fromJson(Map<String, dynamic> json) => ProductVariantModel(
    id: json['id'] as String? ?? '',
    sku: json['sku'] as String? ?? '',
    name: json['name'] as String? ?? '',
    options: (json['options'] as Map<String, dynamic>? ?? const <String, Object?>{}).map(
      (key, value) => MapEntry(key, switch (value) {
        final Object v => v.toString(),
        null => '',
      }),
    ),
    price: switch (json['price_satang']) {
      final num satang => satang.toDouble() / 100,
      _ => (json['price'] as num? ?? 0).toDouble(),
    },
    stock: (json['stock'] as num? ?? 0).toInt(),
    active: json['active'] as bool? ?? true,
    image: switch (json['image']) {
      final String image when image.isNotEmpty => image,
      _ => null,
    },
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    if (id.isNotEmpty) 'id': id,
    'sku': sku,
    'name': name,
    'options': options,
    'price': price,
    'stock': stock,
    'active': active,
    'image': image ?? '',
  };
}

class PageMetaModel {
  const PageMetaModel({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrevious,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasNext;
  final bool hasPrevious;

  factory PageMetaModel.fromJson(Map<String, dynamic> json) => PageMetaModel(
    page: (json['page'] as num? ?? 1).toInt(),
    limit: (json['limit'] as num? ?? 20).toInt(),
    total: (json['total'] as num? ?? 0).toInt(),
    totalPages: (json['total_pages'] as num? ?? 0).toInt(),
    hasNext: json['has_next'] as bool? ?? false,
    hasPrevious: json['has_previous'] as bool? ?? false,
  );

  static const empty = PageMetaModel(
    page: 1,
    limit: 20,
    total: 0,
    totalPages: 0,
    hasNext: false,
    hasPrevious: false,
  );
}

class ProductPageModel {
  const ProductPageModel({required this.items, required this.meta, this.correctedQuery});

  final List<ProductModel> items;
  final PageMetaModel meta;

  /// Set when the search found nothing as typed and these are the results
  /// for the server's spelling correction.
  final String? correctedQuery;

  factory ProductPageModel.fromJson(Map<String, dynamic> json) => ProductPageModel(
    items: (json['items'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => ProductModel.fromJson(.from(item as Map)))
        .toList(growable: false),
    meta: .fromJson(.from(json['meta'] as Map? ?? const <String, Object?>{})),
    correctedQuery: switch (json['corrected_query']) {
      final String query when query.isNotEmpty => query,
      _ => null,
    },
  );
}
