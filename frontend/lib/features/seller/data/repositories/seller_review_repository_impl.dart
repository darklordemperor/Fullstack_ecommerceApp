import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_review_repository.dart';

/// Dio-backed implementation of [SellerReviewRepository].
class SellerReviewRepositoryImpl implements SellerReviewRepository {
  SellerReviewRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<PagedList<ReviewModel>> reviews({required bool unrepliedOnly, int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/reviews',
      queryParameters: {...listPageQuery(page), 'status': unrepliedOnly ? 'unreplied' : 'all'},
    );
    return apiPagedList(response, ReviewModel.fromJson);
  }

  @override
  Future<void> reply(String reviewId, String text) =>
      _dio.put<Object?>('/seller/reviews/$reviewId/reply', data: {'reply': text});

  @override
  Future<void> removeReply(String reviewId) =>
      _dio.delete<Object?>('/seller/reviews/$reviewId/reply');
}
