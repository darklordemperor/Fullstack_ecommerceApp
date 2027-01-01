import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/chat/data/repositories/chat_auto_reply_repository_impl.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_auto_reply.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/chat_auto_reply_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat_auto_reply_provider.g.dart';

@riverpod
ChatAutoReplyRepository chatAutoReplyRepository(Ref ref) =>
    ChatAutoReplyRepositoryImpl(ref.watch(dioProvider));

/// What the shop answers while it is away.
@riverpod
class ChatAutoReply extends _$ChatAutoReply {
  @override
  Future<ChatAutoReplyModel> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(chatAutoReplyRepositoryProvider).read();
  }

  /// Returns why it failed; null when it was saved.
  Future<Object?> save(ChatAutoReplyModel reply) async {
    final repository = ref.read(chatAutoReplyRepositoryProvider);
    try {
      final saved = await repository.save(reply);
      if (ref.mounted) state = AsyncData(saved);
      return null;
    } catch (error) {
      return error;
    }
  }
}
