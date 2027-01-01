import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/points/domain/entities/points_models.dart';
import 'package:ecommerce_frontend/features/points/domain/repositories/points_repository.dart';

/// Dio-backed implementation of [PointsRepository].
class PointsRepositoryImpl implements PointsRepository {
  PointsRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<PointsWallet> mine() async {
    final response = await _dio.get<Object?>('/users/me/points');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
