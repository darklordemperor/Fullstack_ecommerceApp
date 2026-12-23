import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

/// Products suggested on the page of another one.
class RelatedProducts {
  const RelatedProducts({required this.boughtTogether, required this.similar});

  factory RelatedProducts.fromJson(Map<String, dynamic> json) {
    List<ProductModel> list(String key) => [
      for (final item in json[key] as List<dynamic>? ?? const <dynamic>[])
        ProductModel.fromJson(.from(item as Map)),
    ];
    return RelatedProducts(boughtTogether: list('bought_together'), similar: list('similar'));
  }

  final List<ProductModel> boughtTogether;
  final List<ProductModel> similar;
}
