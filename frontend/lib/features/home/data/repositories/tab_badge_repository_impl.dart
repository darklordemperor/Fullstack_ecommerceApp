import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/tab_badge_counts.dart';
import 'package:ecommerce_frontend/features/home/domain/repositories/tab_badge_repository.dart';

class TabBadgeRepositoryImpl implements TabBadgeRepository {
  const TabBadgeRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<TabBadgeCounts> counts() async {
    final response = await _dio.get<Object?>(ApiPaths.badges);
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
