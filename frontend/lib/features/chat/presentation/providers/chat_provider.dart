import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/chat_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat_provider.g.dart';

@Riverpod(keepAlive: true)
ChatRepository chatRepository(Ref ref) => ChatRepositoryImpl(ref.read(dioProvider));

/// The user's conversations as a customer or as a shop, a page at a time.
@riverpod
class Conversations extends _$Conversations with PagedListNotifier<ConversationModel> {
  @override
  Future<PagedList<ConversationModel>> build(ChatSide side) {
    ref
      ..watch(sessionEpochProvider)
      ..watch(chatRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ConversationModel>> fetchPage(int page) =>
      ref.read(chatRepositoryProvider).conversations(side, page: page);

  @override
  Object keyOf(ConversationModel item) => item.id;
}

/// Unread messages in the user's conversations as [side]: the badge on the
/// Account tab and on its chat rows. There is no live connection, so it is
/// refreshed when the Account tab opens and after a chat is read.
@riverpod
Future<int> chatUnread(Ref ref, ChatSide side) {
  ref
    ..watch(sessionEpochProvider)
    ..watch(chatRepositoryProvider);
  return ref.read(chatRepositoryProvider).unread(side);
}

/// Unread chat messages for the Account tab: the customer's chats plus, for
/// an approved seller, the shop's.
@riverpod
int chatUnreadTotal(Ref ref) {
  int count(ChatSide side) => switch (ref.watch(chatUnreadProvider(side)).value) {
    final value? => value,
    null => 0,
  };
  final approvedSeller = ref.watch(
    authProvider.select((auth) => auth.user?.isApprovedSeller == true),
  );
  return count(ChatSide.customer) + (approvedSeller ? count(ChatSide.seller) : 0);
}

/// The messages of one open conversation, oldest first.
class ChatThreadState {
  const ChatThreadState({
    required this.messages,
    required this.hasBefore,
    this.loadingOlder = false,
    this.sending = false,
    this.sendErrorSerial = 0,
    this.sendError,
  });

  final List<ChatMessageModel> messages;
  final bool hasBefore;
  final bool loadingOlder;
  final bool sending;

  /// Grows with every failed send so the screen can show each failure once.
  final int sendErrorSerial;
  final Object? sendError;

  ChatThreadState copyWith({
    List<ChatMessageModel>? messages,
    bool? hasBefore,
    bool? loadingOlder,
    bool? sending,
    int? sendErrorSerial,
    Object? sendError,
  }) => ChatThreadState(
    messages: messages ?? this.messages,
    hasBefore: hasBefore ?? this.hasBefore,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    sending: sending ?? this.sending,
    sendErrorSerial: sendErrorSerial ?? this.sendErrorSerial,
    sendError: sendError ?? this.sendError,
  );
}

/// Merges two message lists by id, oldest first. Ids are MongoDB ObjectIds,
/// whose hex order is creation order.
List<ChatMessageModel> mergeChatMessages(
  List<ChatMessageModel> current,
  List<ChatMessageModel> incoming,
) {
  final byId = <String, ChatMessageModel>{
    for (final message in current) message.id: message,
    for (final message in incoming) message.id: message,
  };
  return byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
}

@riverpod
class ChatThread extends _$ChatThread {
  @override
  Future<ChatThreadState> build(String conversationId) async {
    ref
      ..watch(sessionEpochProvider)
      ..watch(chatRepositoryProvider);
    final page = await ref.read(chatRepositoryProvider).messages(conversationId);
    // Reading the newest page marked the conversation read on the server.
    if (ref.mounted) ref.invalidate(chatUnreadProvider);
    return ChatThreadState(messages: page.items, hasBefore: page.hasBefore);
  }

  /// Fetches the newest messages and merges them in; the screen calls it
  /// while open, since the app has no live connection.
  Future<void> poll() async {
    final current = state.value;
    if (current == null) return;
    try {
      final page = await ref.read(chatRepositoryProvider).messages(conversationId);
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final merged = mergeChatMessages(latest.messages, page.items);
      state = AsyncData(latest.copyWith(messages: merged));
      // New replies arrived and were marked read by this poll.
      if (merged.length > latest.messages.length) ref.invalidate(chatUnreadProvider);
    } catch (_) {
      // A failed poll keeps what is shown; the next one tries again.
    }
  }

  Future<void> loadOlder() async {
    final current = state.value;
    if (current == null || !current.hasBefore || current.loadingOlder || current.messages.isEmpty) {
      return;
    }
    state = AsyncData(current.copyWith(loadingOlder: true));
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .messages(conversationId, beforeId: current.messages.first.id);
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          messages: mergeChatMessages(latest.messages, page.items),
          hasBefore: page.hasBefore,
          loadingOlder: false,
        ),
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = AsyncData((state.value ?? current).copyWith(loadingOlder: false));
    }
  }

  /// Sends [body]; true when the server stored it.
  Future<bool> send(String body) async {
    final current = state.value;
    if (current == null || current.sending) return false;
    state = AsyncData(current.copyWith(sending: true));
    try {
      final message = await ref.read(chatRepositoryProvider).send(conversationId, body);
      if (!ref.mounted) return true;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(messages: mergeChatMessages(latest.messages, [message]), sending: false),
      );
      return true;
    } catch (error) {
      if (!ref.mounted) return false;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          sending: false,
          sendErrorSerial: latest.sendErrorSerial + 1,
          sendError: error,
        ),
      );
      return false;
    }
  }
}

/// Starting a chat from a product or shop page.
class ChatStartState {
  const ChatStartState({this.running = false, this.errorSerial = 0, this.error});

  final bool running;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class ChatStart extends _$ChatStart {
  @override
  ChatStartState build() {
    ref.watch(sessionEpochProvider);
    return const ChatStartState();
  }

  /// Writes the first message; returns the conversation to open, or null
  /// when it failed (the error is in the state).
  Future<ConversationModel?> start({
    required String sellerId,
    required String body,
    String? productId,
  }) async {
    if (state.running) return null;
    state = ChatStartState(running: true, errorSerial: state.errorSerial);
    try {
      final started = await ref
          .read(chatRepositoryProvider)
          .start(sellerId: sellerId, body: body, productId: productId);
      if (!ref.mounted) return started.conversation;
      state = ChatStartState(errorSerial: state.errorSerial);
      ref.invalidate(conversationsProvider(ChatSide.customer));
      return started.conversation;
    } catch (error) {
      if (!ref.mounted) return null;
      state = ChatStartState(errorSerial: state.errorSerial + 1, error: error);
      return null;
    }
  }
}
