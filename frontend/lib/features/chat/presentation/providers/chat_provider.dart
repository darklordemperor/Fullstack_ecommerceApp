import 'dart:async';
import 'dart:math';

import 'package:ecommerce_frontend/core/lifecycle/app_shown.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/chat_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat_provider.g.dart';

@Riverpod(keepAlive: true)
ChatRepository chatRepository(Ref ref) => ChatRepositoryImpl(ref.read(dioProvider));

/// The user's conversations as a customer or as a shop, a page at a time.
@riverpod
class Conversations extends _$Conversations with PagedListNotifierMixin<ConversationModel> {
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
/// an approved seller or a shop's staff, the shop's.
@riverpod
int chatUnreadTotal(Ref ref) {
  final approvedSeller = ref.watch(
    authProvider.select((auth) => auth.user?.isApprovedSeller == true),
  );
  final staff = ref.watch(
    myShopWorkProvider.select((work) => work.value?.may(.customers) ?? false),
  );
  final asCustomer = ref.watch(chatUnreadProvider(.customer)).value ?? 0;
  if (!approvedSeller && !staff) return asCustomer;
  return asCustomer + (ref.watch(chatUnreadProvider(.seller)).value ?? 0);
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
    this.blockedBy,
    this.blockChanging = false,
  });

  final List<ChatMessageModel> messages;
  final bool hasBefore;
  final bool loadingOlder;
  final bool sending;

  /// Grows with every failed action (send, block, unblock) so the screen can
  /// show each failure once.
  final int sendErrorSerial;
  final Object? sendError;

  /// The side that blocked the conversation; nobody can write while set.
  final ChatSide? blockedBy;
  final bool blockChanging;

  /// [withBlock] removes a block; a null [blockedBy] here keeps it.
  ChatThreadState copyWith({
    List<ChatMessageModel>? messages,
    bool? hasBefore,
    bool? loadingOlder,
    bool? sending,
    int? sendErrorSerial,
    Object? sendError,
    ChatSide? blockedBy,
    bool? blockChanging,
  }) => ChatThreadState(
    messages: messages ?? this.messages,
    hasBefore: hasBefore ?? this.hasBefore,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    sending: sending ?? this.sending,
    sendErrorSerial: sendErrorSerial ?? this.sendErrorSerial,
    sendError: sendError ?? this.sendError,
    blockedBy: blockedBy ?? this.blockedBy,
    blockChanging: blockChanging ?? this.blockChanging,
  );

  /// This state with the server's current block, which may be none.
  ChatThreadState withBlock(ChatSide? side) => ChatThreadState(
    messages: messages,
    hasBefore: hasBefore,
    loadingOlder: loadingOlder,
    sending: sending,
    sendErrorSerial: sendErrorSerial,
    sendError: sendError,
    blockedBy: side,
    blockChanging: blockChanging,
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
  StreamSubscription<ChatStreamEvent>? _changes;
  Timer? _reconnect;
  int _failures = 0;

  @override
  Future<ChatThreadState> build(String conversationId) async {
    ref
      ..watch(sessionEpochProvider)
      ..watch(chatRepositoryProvider)
      ..onDispose(_stopListening)
      // Reading a message marks it read: not while nobody can see it.
      ..listen(appShownProvider, (_, shown) => shown ? _catchUp() : _stopListening());
    final page = await ref.read(chatRepositoryProvider).messages(conversationId);
    // Reading the newest page marked the conversation read on the server.
    if (ref.mounted) {
      ref.invalidate(chatUnreadProvider);
      // The live events belong to what was just loaded; dispose stops them.
      // ignore: flutter_skill_lints/build_calls_mutating_instance_method
      if (ref.read(appShownProvider)) _listen();
    }
    return ChatThreadState(
      messages: page.items,
      hasBefore: page.hasBefore,
      blockedBy: page.blockedBy,
    );
  }

  /// Follows the conversation's live events while the chat is open: each
  /// change reads the newest page again (which also marks it read).
  void _listen() {
    _changes = ref
        .read(chatRepositoryProvider)
        .changes(conversationId)
        .listen(
          (event) {
            if (event == .connected) {
              _failures = 0;
            } else {
              unawaited(poll());
            }
          },
          onError: (Object _) => _scheduleReconnect(),
          onDone: _scheduleReconnect,
          cancelOnError: true,
        );
  }

  /// The server ends streams every few minutes and connections drop: wait
  /// 1, 2, 4 ... up to 30 s after repeated failures, then catch up on what
  /// changed meanwhile and listen again.
  void _scheduleReconnect() {
    _changes = null;
    if (!ref.mounted) return;
    final delay = Duration(seconds: min(30, 1 << min(_failures, 5)));
    _failures++;
    _reconnect?.cancel();
    _reconnect = Timer(delay, () {
      if (ref.mounted) _catchUp();
    });
  }

  void _catchUp() {
    _stopListening();
    unawaited(poll());
    _listen();
  }

  void _stopListening() {
    unawaited(_changes?.cancel());
    _changes = null;
    _reconnect?.cancel();
    _reconnect = null;
  }

  /// Fetches the newest messages and merges them in, after a live event or
  /// a reconnect.
  Future<void> poll() async {
    final current = state.value;
    if (current == null) return;
    try {
      final page = await ref.read(chatRepositoryProvider).messages(conversationId);
      if (!ref.mounted) return;
      final latest = state.value ?? current;
      final merged = mergeChatMessages(latest.messages, page.items);
      // The page repeats the conversation's block, so a block by the other
      // side shows within one poll.
      state = AsyncData(latest.copyWith(messages: merged).withBlock(page.blockedBy));
      // New replies arrived and were marked read by this poll.
      if (merged.length > latest.messages.length) ref.invalidate(chatUnreadProvider);
    } catch (error) {
      // A failed poll keeps what is shown; the next one tries again.
      debugPrint('Chat refresh failed: $error');
    }
  }

  Future<void> loadOlder() async {
    final current = state.value;
    final oldest = current?.messages.firstOrNull;
    if (current == null || oldest == null || !current.hasBefore || current.loadingOlder) return;
    state = AsyncData(current.copyWith(loadingOlder: true));
    try {
      final page = await ref
          .read(chatRepositoryProvider)
          .messages(conversationId, beforeId: oldest.id);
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
  Future<bool> send(String body) => _send((repository) => repository.send(conversationId, body));

  /// Sends a photo with [body] under it; true when the server stored it.
  Future<bool> sendPhoto(Uint8List bytes, String fileName, String body) =>
      _send((repository) => repository.sendPhoto(conversationId, bytes, fileName, body: body));

  Future<bool> _send(Future<ChatMessageModel> Function(ChatRepository repository) post) async {
    final current = state.value;
    if (current == null || current.sending) return false;
    state = AsyncData(current.copyWith(sending: true));
    try {
      final message = await post(ref.read(chatRepositoryProvider));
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
      // A send refused because the chat was just blocked: show the block.
      await poll();
      return false;
    }
  }

  /// Blocks the conversation, or with [blocked] false lifts the user's own
  /// block; true when the server agreed.
  Future<bool> setBlocked({required bool blocked}) async {
    final current = state.value;
    if (current == null || current.blockChanging) return false;
    state = AsyncData(current.copyWith(blockChanging: true));
    try {
      final repository = ref.read(chatRepositoryProvider);
      final conversation = blocked
          ? await repository.block(conversationId)
          : await repository.unblock(conversationId);
      if (!ref.mounted) return true;
      final latest = state.value ?? current;
      state = AsyncData(latest.copyWith(blockChanging: false).withBlock(conversation.blockedBy));
      ref.invalidate(conversationsProvider);
      return true;
    } catch (error) {
      if (!ref.mounted) return false;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          blockChanging: false,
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
      ref.invalidate(conversationsProvider(.customer));
      return started.conversation;
    } catch (error) {
      if (!ref.mounted) return null;
      state = ChatStartState(errorSerial: state.errorSerial + 1, error: error);
      return null;
    }
  }
}
