/// Something the catalog search can jump to while the customer types.
sealed class SearchOption {
  const SearchOption();
}

/// A search made before on this device.
final class RecentSearchOption extends SearchOption {
  const RecentSearchOption(this.text);

  final String text;
}

/// A product category whose name, in English or Thai, contains the text.
final class CategoryOption extends SearchOption {
  const CategoryOption(this.category);

  /// The API value.
  final String category;
}

final class ProductOption extends SearchOption {
  const ProductOption({required this.id, required this.name});

  factory ProductOption.fromJson(Map<String, dynamic> json) =>
      ProductOption(id: json['id'] as String? ?? '', name: json['name'] as String? ?? '');

  final String id;
  final String name;
}

final class ShopOption extends SearchOption {
  const ShopOption({required this.sellerId, required this.shopName});

  factory ShopOption.fromJson(Map<String, dynamic> json) => ShopOption(
    sellerId: json['seller_id'] as String? ?? '',
    shopName: json['shop_name'] as String? ?? '',
  );

  final String sellerId;
  final String shopName;
}
