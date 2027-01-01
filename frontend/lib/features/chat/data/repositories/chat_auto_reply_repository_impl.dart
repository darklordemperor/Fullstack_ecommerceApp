import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_auto_reply.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/chat_auto_reply_repository.dart';

/// Dio-backed implementation of [ChatAutoReplyRepository].
class ChatAutoReplyRepositoryImpl implements ChatAutoReplyRepository {
  ChatAutoReplyRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<ChatAutoReplyModel> read() async {
    final response = await _dio.get<Object?>('/seller/chat-auto-reply');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ChatAutoReplyModel> save(ChatAutoReplyModel reply) async {
    final response = await _dio.put<Object?>('/seller/chat-auto-reply', data: reply.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
