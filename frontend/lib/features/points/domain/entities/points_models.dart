import 'dart:math';

/// The customer's loyalty points. One point is one baht off a checkout.
final class PointsWallet {
  const PointsWallet({
    this.balance = 0,
    this.owed = 0,
    this.expiringPoints = 0,
    this.expiringAt,
    this.entries = const [],
  });

  factory PointsWallet.fromJson(Map<String, dynamic> json) => PointsWallet(
    balance: (json['balance'] as num? ?? 0).toInt(),
    owed: (json['owed'] as num? ?? 0).toInt(),
    expiringPoints: (json['expiring_points'] as num? ?? 0).toInt(),
    expiringAt: .tryParse(json['expiring_at'] as String? ?? '')?.toLocal(),
    entries: [
      for (final item in json['entries'] as List<dynamic>? ?? const [])
        .fromJson(.from(item as Map)),
    ],
  );

  /// The same rule as the API: points pay at most half of the products.
  static const _maxPercent = 50;

  final int balance;

  /// Spent already when their order was refunded; new points pay them first.
  final int owed;

  /// The next points to expire, and when.
  final int expiringPoints;
  final DateTime? expiringAt;
  final List<PointsEntry> entries;

  /// How many points a checkout takes whose products cost [itemsSatang] after
  /// every other discount.
  int usableFor(int itemsSatang) => min(balance, max(itemsSatang, 0) * _maxPercent ~/ 100 ~/ 100);
}

/// Why points came or went.
enum PointsChange {
  earned,
  spent,
  released,
  returned,
  takenBack;

  static PointsChange parse(String? value) => switch (value) {
    'spent' => spent,
    'released' => released,
    'returned' => returned,
    'taken_back' => takenBack,
    _ => earned,
  };
}

final class PointsEntry {
  const PointsEntry({
    required this.id,
    required this.change,
    required this.points,
    required this.createdAt,
  });

  factory PointsEntry.fromJson(Map<String, dynamic> json) => PointsEntry(
    id: json['id'] as String? ?? '',
    change: .parse(json['kind'] as String?),
    points: (json['points'] as num? ?? 0).toInt(),
    createdAt: .tryParse(json['created_at'] as String? ?? '')?.toLocal(),
  );

  final String id;
  final PointsChange change;

  /// Negative when points went.
  final int points;
  final DateTime? createdAt;
}
