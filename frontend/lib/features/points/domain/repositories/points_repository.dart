import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';

/// Domain contract for loyalty points.
// ignore: one_member_abstracts, the same shape as every other repository.
abstract interface class PointsRepository {
  Future<PointsWallet> mine();
}
