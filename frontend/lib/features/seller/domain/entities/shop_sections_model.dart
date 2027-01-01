import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// Products under a name of the shop's own.
typedef ShopSection = ({String name, List<String> productIds});

/// How a shop arranges the top of its page.
class ShopSectionsModel {
  const ShopSectionsModel({
    this.featured = const [],
    this.sections = const [],
    this.products = const {},
  });

  factory ShopSectionsModel.fromJson(Map<String, dynamic> json) => ShopSectionsModel(
    featured: _ids(json['featured']),
    sections: [
      for (final section in json['sections'] as List<dynamic>? ?? const [])
        if (section case {'name': final String name})
          (name: name, productIds: _ids(section['product_ids'])),
    ],
    products: {for (final product in _products(json['products'])) product.id: product},
  );

  static const maxSections = 10;
  static const maxNameLength = 40;
  static const maxFeatured = 10;
  static const maxSectionProducts = 30;

  final List<String> featured;
  final List<ShopSection> sections;

  /// The products named above, by id.
  final Map<String, ProductModel> products;

  /// Another section already has [name], whatever its case.
  bool hasSection(String name) =>
      sections.any((section) => section.name.toLowerCase() == name.toLowerCase());

  ShopSectionsModel withFeatured(List<String> ids) =>
      ShopSectionsModel(featured: ids, sections: sections, products: products);

  ShopSectionsModel withSections(List<ShopSection> changed) =>
      ShopSectionsModel(featured: featured, sections: changed, products: products);

  Map<String, dynamic> toJson() => {
    'featured': featured,
    'sections': [
      for (final section in sections) {'name': section.name, 'product_ids': section.productIds},
    ],
  };

  static List<String> _ids(Object? json) => [
    if (json is List)
      for (final id in json) '$id',
  ];
}

/// The top of a shop's page for shoppers.
class ShopSectionsView {
  const ShopSectionsView({this.featured = const [], this.sections = const []});

  factory ShopSectionsView.fromJson(Map<String, dynamic> json) => ShopSectionsView(
    featured: _products(json['featured']),
    sections: [
      for (final section in json['sections'] as List<dynamic>? ?? const [])
        if (section case {'name': final String name})
          (name: name, products: _products(section['products'])),
    ],
  );

  final List<ProductModel> featured;
  final List<({String name, List<ProductModel> products})> sections;
}

List<ProductModel> _products(Object? json) => [
  if (json is List)
    for (final product in json.cast<Map<String, dynamic>>()) .fromJson(product),
];
