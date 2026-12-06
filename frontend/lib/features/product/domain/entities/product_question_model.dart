/// A public question about a product and, once given, the seller's answer.
class ProductQuestionModel {
  const ProductQuestionModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.customerName,
    required this.question,
    required this.answer,
    required this.answeredAt,
    required this.createdAt,
  });

  final String id;
  final String productId;

  /// Set in the seller inbox; null on the public product list.
  final String? productName;
  final String customerName;
  final String question;

  /// Null until the seller answers.
  final String? answer;
  final DateTime? answeredAt;
  final DateTime? createdAt;

  bool get isAnswered => answer != null;

  factory ProductQuestionModel.fromJson(Map<String, dynamic> json) => ProductQuestionModel(
        id: json['id'] as String? ?? '',
        productId: json['product_id'] as String? ?? '',
        productName: switch (json['product_name']) {
          final String name when name.isNotEmpty => name,
          _ => null,
        },
        customerName: json['customer_name'] as String? ?? '',
        question: json['question'] as String? ?? '',
        answer: switch (json['answer']) {
          final String answer when answer.trim().isNotEmpty => answer,
          _ => null,
        },
        answeredAt: DateTime.tryParse(json['answered_at'] as String? ?? ''),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      );
}
