import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/quick_reply_repository.dart';

/// Dio-backed implementation of [QuickReplyRepository].
class QuickReplyRepositoryImpl implements QuickReplyRepository {
  QuickReplyRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<String>> replies() async {
    final response = await _dio.get<Object?>('/seller/quick-replies');
    return apiPayload<List<dynamic>>(response).cast<String>();
  }

  @override
  Future<List<String>> save(List<String> replies) async {
    final response = await _dio.put<Object?>('/seller/quick-replies', data: {'replies': replies});
    return apiPayload<List<dynamic>>(response).cast<String>();
  }
}
