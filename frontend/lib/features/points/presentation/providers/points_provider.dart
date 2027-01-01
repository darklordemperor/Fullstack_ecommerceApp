import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/points/data/repositories/points_repository_impl.dart';
import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';
import 'package:ecommerce_frontend/features/points/domain/repositories/points_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'points_provider.g.dart';

@riverpod
PointsRepository pointsRepository(Ref ref) => PointsRepositoryImpl(ref.watch(dioProvider));

/// The signed-in customer's points.
@riverpod
Future<PointsWallet> pointsWallet(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(pointsRepositoryProvider).mine();
}

/// Whether the checkout on screen is to spend points.
@riverpod
class SpendPoints extends _$SpendPoints {
  @override
  bool build() => false;

  void choose({required bool spend}) => state = spend;
}
