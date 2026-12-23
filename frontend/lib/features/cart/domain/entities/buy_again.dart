import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';

/// Why fewer units of a line went back into the cart than were ordered.
enum BuyAgainReason {
  unavailable,
  soldOut,
  fewerLeft;

  static BuyAgainReason? fromApi(Object? value) => switch (value) {
    null || '' => null,
    'sold_out' => soldOut,
    'fewer_left' => fewerLeft,
    // Anything newer than this app still was not added in full.
    _ => unavailable,
  };
}

final class BuyAgainLine {
  const BuyAgainLine({
    required this.name,
    required this.variantName,
    required this.requested,
    required this.added,
    required this.reason,
  });

  factory BuyAgainLine.fromJson(Map<String, dynamic> json) => BuyAgainLine(
    name: json['name'] as String? ?? '',
    variantName: json['variant_name'] as String? ?? '',
    requested: (json['requested'] as num? ?? 0).toInt(),
    added: (json['added'] as num? ?? 0).toInt(),
    reason: .fromApi(json['reason']),
  );

  final String name;
  final String variantName;
  final int requested;
  final int added;

  /// Null when every unit was added.
  final BuyAgainReason? reason;

  String get label => variantName.isEmpty ? name : '$name ($variantName)';
}

/// The cart after a past order was put back into it.
final class BuyAgainResult {
  const BuyAgainResult({required this.cart, required this.added, required this.lines});

  factory BuyAgainResult.fromJson(Map<String, dynamic> json) => BuyAgainResult(
    cart: .fromJson(json['cart'] as Map<String, dynamic>? ?? const {}),
    added: (json['added'] as num? ?? 0).toInt(),
    lines: [
      for (final line in json['lines'] as List<dynamic>? ?? const [])
        .fromJson(line as Map<String, dynamic>),
    ],
  );

  final CartModel cart;

  /// Units added over all lines.
  final int added;
  final List<BuyAgainLine> lines;

  List<BuyAgainLine> get missing => [
    for (final line in lines)
      if (line.reason != null) line,
  ];
}
