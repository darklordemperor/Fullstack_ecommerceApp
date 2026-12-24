import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/review_vote_repository.dart';

/// Dio-backed implementation of [ReviewVoteRepository].
class ReviewVoteRepositoryImpl implements ReviewVoteRepository {
  ReviewVoteRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Set<String>> votedIn(String productId) async {
    final response = await _dio.get<Object?>('/products/$productId/reviews/helpful');
    return {...(apiPayload<List<dynamic>?>(response) ?? const <dynamic>[]).cast<String>()};
  }

  @override
  Future<void> setHelpful(String reviewId, {required bool helpful}) async {
    final path = '/reviews/$reviewId/helpful';
    helpful ? await _dio.put<Object?>(path) : await _dio.delete<Object?>(path);
  }
}
