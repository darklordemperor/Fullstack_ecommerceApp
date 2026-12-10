import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/chat_repository.dart';

/// Dio-backed implementation of [ChatRepository].
class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<PagedList<ConversationModel>> conversations(ChatSide side, {int page = 1}) async {
    final response = await _dio.get<Object?>(
      side == ChatSide.seller ? '/seller/conversations' : '/conversations',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, ConversationModel.fromJson);
  }

  @override
  Future<StartedChat> start({
    required String sellerId,
    required String body,
    String? productId,
  }) async {
    final response = await _dio.post<Object?>(
      '/conversations',
      data: {'seller_id': sellerId, 'body': body, 'product_id': ?productId},
    );
    final data = apiPayload<Map<String, dynamic>>(response);
    return StartedChat(
      conversation: ConversationModel.fromJson(
        Map<String, dynamic>.from(data['conversation'] as Map),
      ),
      message: ChatMessageModel.fromJson(Map<String, dynamic>.from(data['message'] as Map)),
    );
  }

  @override
  Future<ChatMessagePage> messages(String conversationId, {String? beforeId}) async {
    final response = await _dio.get<Object?>(
      '/conversations/$conversationId/messages',
      queryParameters: {'before': ?beforeId},
    );
    return ChatMessagePage.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ChatMessageModel> send(String conversationId, String body) async {
    final response = await _dio.post<Object?>(
      '/conversations/$conversationId/messages',
      data: {'body': body},
    );
    return ChatMessageModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<int> unread(ChatSide side) async {
    final response = await _dio.get<Object?>(
      side == ChatSide.seller ? '/seller/conversations/unread' : '/conversations/unread',
    );
    return (apiPayload<Map<String, dynamic>>(response)['unread'] as num).toInt();
  }

  @override
  Future<ConversationModel> block(String conversationId) async {
    final response = await _dio.put<Object?>('/conversations/$conversationId/block');
    return ConversationModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ConversationModel> unblock(String conversationId) async {
    final response = await _dio.delete<Object?>('/conversations/$conversationId/block');
    return ConversationModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Stream<ChatStreamEvent> changes(String conversationId) async* {
    final response = await _dio.get<ResponseBody>(
      '/conversations/$conversationId/events',
      options: Options(
        responseType: ResponseType.stream,
        headers: {'Accept': 'text/event-stream'},
        // The server sends a comment every 20 s; longer silence means the
        // connection died, so the read fails and the caller reconnects.
        receiveTimeout: const Duration(seconds: 45),
      ),
    );
    final body = response.data;
    if (body == null) return;
    final lines = body.stream
        .map((chunk) => chunk.toList())
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      if (line == ': connected') yield ChatStreamEvent.connected;
      if (line == 'event: changed') yield ChatStreamEvent.changed;
    }
  }
}
