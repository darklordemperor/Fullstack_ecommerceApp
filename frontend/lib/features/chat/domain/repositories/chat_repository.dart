import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';

/// Domain contract for customer-shop chats.
abstract interface class ChatRepository {
  /// One page (1-based) of the user's conversations as [side], most recent
  /// activity first.
  Future<PagedList<ConversationModel>> conversations(ChatSide side, {int page = 1});

  /// Writes to a shop, opening the conversation when there is none.
  Future<StartedChat> start({required String sellerId, required String body, String? productId});

  /// The newest messages, or the ones before [beforeId]. Reading the newest
  /// page marks the conversation read.
  Future<ChatMessagePage> messages(String conversationId, {String? beforeId});

  Future<ChatMessageModel> send(String conversationId, String body);

  /// Sends a photo, with [body] under it unless that is empty.
  Future<ChatMessageModel> sendPhoto(
    String conversationId,
    Uint8List bytes,
    String fileName, {
    String body = '',
  });

  /// Unread messages across the user's conversations as [side].
  Future<int> unread(ChatSide side);

  /// Stops both sides writing in the conversation; returns it as it is now.
  Future<ConversationModel> block(String conversationId);

  /// Lifts the user's own block; returns the conversation as it is now.
  Future<ConversationModel> unblock(String conversationId);

  /// The conversation's live events. Ends when the server closes the
  /// stream (every few minutes, or on shutdown) and errors when the
  /// connection fails; callers reconnect.
  Stream<ChatStreamEvent> changes(String conversationId);
}
