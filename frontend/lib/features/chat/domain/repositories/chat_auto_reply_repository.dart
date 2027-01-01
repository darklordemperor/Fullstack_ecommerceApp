import 'package:ecommerce_frontend/features/chat/domain/entities/chat_auto_reply.dart';

/// Domain contract for what a shop answers while it is away.
abstract interface class ChatAutoReplyRepository {
  Future<ChatAutoReplyModel> read();

  Future<ChatAutoReplyModel> save(ChatAutoReplyModel reply);
}
