class CartItemModel {
  const CartItemModel({
    required this.productId,
    this.variantId = '',
    this.variantSku = '',
    this.variantName = '',
    required this.sellerId,
    required this.sellerName,
    required this.name,
    required this.price,
    required this.image,
    required this.quantity,
    this.regularPrice,
    this.quantityDiscountPercent = 0,
  });

  final String productId;
  final String variantId;
  final String variantSku;
  final String variantName;
  final String sellerId;
  final String sellerName;
  final String name;
  final double price;
  final String image;
  final int quantity;

  /// The price before a flash sale or quantity discount; null without one.
  final double? regularPrice;

  /// The quantity discount in [price]; 0 when it has none.
  final int quantityDiscountPercent;
  double get subtotal => price * quantity;
  String get lineId => '$productId:$variantId';
  CartLineSelection get selection => CartLineSelection(productId: productId, variantId: variantId);

  CartItemModel copyWith({
    String? productId,
    String? variantId,
    String? variantSku,
    String? variantName,
    String? sellerId,
    String? sellerName,
    String? name,
    double? price,
    String? image,
    int? quantity,
    double? regularPrice,
    int? quantityDiscountPercent,
  }) => CartItemModel(
    productId: productId ?? this.productId,
    variantId: variantId ?? this.variantId,
    variantSku: variantSku ?? this.variantSku,
    variantName: variantName ?? this.variantName,
    sellerId: sellerId ?? this.sellerId,
    sellerName: sellerName ?? this.sellerName,
    name: name ?? this.name,
    price: price ?? this.price,
    image: image ?? this.image,
    quantity: quantity ?? this.quantity,
    regularPrice: regularPrice ?? this.regularPrice,
    quantityDiscountPercent: quantityDiscountPercent ?? this.quantityDiscountPercent,
  );

  factory CartItemModel.fromJson(Map<String, dynamic> json) => CartItemModel(
    productId: json['product_id'] as String? ?? '',
    variantId: json['variant_id'] as String? ?? '',
    variantSku: json['variant_sku'] as String? ?? '',
    variantName: json['variant_name'] as String? ?? '',
    sellerId: json['seller_id'] as String? ?? '',
    sellerName: json['seller_name'] as String? ?? 'Shop',
    name: json['name'] as String? ?? '',
    price: switch (json['price_satang']) {
      final num satang => satang.toDouble() / 100,
      _ => (json['price'] as num? ?? 0).toDouble(),
    },
    image: json['image'] as String? ?? '',
    quantity: (json['quantity'] as num? ?? 0).toInt(),
    // Only sent on lines with a flash sale or quantity discount.
    regularPrice: switch (json['regular_price_satang']) {
      final num satang when satang > 0 => satang / 100,
      _ => null,
    },
    quantityDiscountPercent: (json['quantity_discount_percent'] as num? ?? 0).toInt(),
  );
}

/// A line set aside for later, with today's price and stock.
class SavedCartItem {
  const SavedCartItem({required this.line, required this.stock});

  factory SavedCartItem.fromJson(Map<String, dynamic> json) =>
      SavedCartItem(line: .fromJson(json), stock: (json['stock'] as num? ?? 0).toInt());

  final CartItemModel line;

  /// 0 when it cannot be bought now: sold out, or no longer for sale.
  final int stock;

  String get lineId => line.lineId;
}

class CartModel {
  const CartModel({required this.id, required this.items, this.savedItems = const []});
  final String id;
  final List<CartItemModel> items;

  /// Set aside for later, newest first; never part of a checkout.
  final List<SavedCartItem> savedItems;

  CartModel copyWith({String? id, List<CartItemModel>? items, List<SavedCartItem>? savedItems}) =>
      CartModel(
        id: id ?? this.id,
        items: items ?? this.items,
        savedItems: savedItems ?? this.savedItems,
      );

  /// Units of one line in the cart.
  int quantityOf(CartLineSelection line) =>
      items.where((item) => item.lineId == line.lineId).fold(0, (sum, item) => sum + item.quantity);

  /// Builds a new set on each call.
  Set<String> allLineIds() => {for (final item in items) item.lineId};

  int get count => items.map((item) => item.productId).toSet().length;
  double get total => items.fold(0, (sum, item) => sum + item.subtotal);
  List<CartItemModel> selectedItems(Set<String> selectedLineIds) =>
      items.where((item) => selectedLineIds.contains(item.lineId)).toList();
  int selectedCount(Set<String> selectedLineIds) => selectedItems(selectedLineIds).length;
  double selectedTotal(Set<String> selectedLineIds) =>
      selectedItems(selectedLineIds).fold(0, (sum, item) => sum + item.subtotal);

  /// The lines grouped by shop, in the order shops first appear. Builds a
  /// new list on each call: call it once per use.
  List<CartShopGroup> groupByShop() {
    final groups = <String, CartShopGroup>{};
    for (final item in items) {
      final key = item.sellerId.isEmpty ? item.sellerName : item.sellerId;
      final existing = groups[key];
      if (existing == null) {
        groups[key] = CartShopGroup(
          sellerId: item.sellerId,
          sellerName: item.sellerName,
          items: [item],
        );
      } else {
        existing.items.add(item);
      }
    }
    return groups.values.toList();
  }

  factory CartModel.empty() => const CartModel(id: '', items: []);
  factory CartModel.fromJson(Map<String, dynamic> json) => CartModel(
    id: json['id'] as String? ?? '',
    items: _mergeDuplicateItems(
      (json['items'] as List<dynamic>? ?? const [])
          .map((e) => CartItemModel.fromJson(.from(e as Map)))
          .toList(),
    ),
    savedItems: [
      for (final item in json['saved_items'] as List<dynamic>? ?? const [])
        .fromJson(.from(item as Map)),
    ],
  );
}

class CartShopGroup {
  CartShopGroup({required this.sellerId, required this.sellerName, required this.items});

  final String sellerId;
  final String sellerName;
  final List<CartItemModel> items;

  Set<String> lineIdSet() => items.map((item) => item.lineId).toSet();
}

class CartLineSelection {
  const CartLineSelection({required this.productId, this.variantId = ''});

  final String productId;
  final String variantId;

  String get lineId => '$productId:$variantId';

  Map<String, dynamic> toJson() => {
    'product_id': productId,
    if (variantId.isNotEmpty) 'variant_id': variantId,
  };
}

List<CartItemModel> _mergeDuplicateItems(List<CartItemModel> items) {
  final merged = <String, CartItemModel>{};
  for (final item in items) {
    final lineId = '${item.productId}:${item.variantId}';
    final existing = merged[lineId];
    merged[lineId] = existing == null
        ? item
        : existing.copyWith(quantity: existing.quantity + item.quantity);
  }
  return merged.values.toList();
}
