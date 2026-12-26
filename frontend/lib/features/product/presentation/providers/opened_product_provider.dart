import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'opened_product_provider.g.dart';

/// What the card of a product already showed of it.
class ProductPreview {
  const ProductPreview({
    required this.id,
    required this.name,
    required this.image,
    required this.price,
  });

  final String id;
  final String name;
  final String image;

  /// What it costs now, a flash sale included.
  final double price;
}

/// The product card tapped last: its page opens with this while it loads.
@Riverpod(keepAlive: true)
class OpenedProduct extends _$OpenedProduct {
  @override
  ProductPreview? build() => null;

  void open(ProductPreview preview) => state = preview;
}
