import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/home_banner.dart';
import 'package:ecommerce_frontend/features/home/domain/repositories/home_banner_repository.dart';

/// Dio-backed implementation of [HomeBannerRepository].
class HomeBannerRepositoryImpl implements HomeBannerRepository {
  const HomeBannerRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<HomeBanner>> showing() async {
    final response = await _dio.get<Object?>('/banners');
    return apiPayload<List<dynamic>>(response)
        .map((item) => HomeBanner.fromJson(.from(item as Map)))
        .toList(growable: false);
  }

  @override
  Future<void> count({Set<String> shown = const {}, Set<String> tapped = const {}}) => _dio
      .post<Object?>('/banners/views', data: {'shown': shown.toList(), 'tapped': tapped.toList()});
}
