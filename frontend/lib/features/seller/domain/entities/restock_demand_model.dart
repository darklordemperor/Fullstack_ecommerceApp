/// How many customers wait for one of the seller's sold-out products.
class RestockDemandModel {
  const RestockDemandModel({
    required this.productId,
    required this.productName,
    required this.waiting,
  });

  final String productId;
  final String productName;
  final int waiting;

  factory RestockDemandModel.fromJson(Map<String, dynamic> json) => RestockDemandModel(
        productId: json['product_id'] as String? ?? '',
        productName: json['product_name'] as String? ?? '',
        waiting: (json['waiting'] as num? ?? 0).toInt(),
      );
}
