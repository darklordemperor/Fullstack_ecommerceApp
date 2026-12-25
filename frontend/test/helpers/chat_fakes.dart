import 'dart:async';
import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/chat/domain/entities/chat_models.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/chat_repository.dart';

ChatMessageModel chatMessage(
  String id, {
  String body = 'Hello',
  ChatSide side = .customer,
  String? productId,
}) => ChatMessageModel(
  id: id,
  conversationId: 'c1',
  senderSide: side,
  body: body,
  productId: productId,
  createdAt: DateTime(2026, 12, 10, 9, 30),
);

ConversationModel conversation({
  String id = 'c1',
  int sellerUnread = 0,
  int customerUnread = 0,
  ChatSide? lastSenderSide = .customer,
  String lastMessage = 'Is it in stock?',
  ChatSide? blockedBy,
}) => ConversationModel(
  id: id,
  customerName: 'Ada Customer',
  sellerId: 's1',
  shopName: 'Lamp Shop',
  lastMessage: lastMessage,
  lastSenderSide: lastSenderSide,
  lastMessageAt: DateTime(2026, 12, 10),
  customerUnread: customerUnread,
  sellerUnread: sellerUnread,
  blockedBy: blockedBy,
);

/// In-memory [ChatRepository]: [newest] is what the newest page returns,
/// [older] what a page before the first message returns.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({
    List<ConversationModel>? conversations,
    List<ChatMessageModel>? newest,
    this.older = const [],
    this.newestHasBefore = false,
  }) : conversationList = conversations ?? [],
       newest = newest ?? [];

  final List<ConversationModel> conversationList;
  List<ChatMessageModel> newest;
  final List<ChatMessageModel> older;
  final bool newestHasBefore;
  final sent = <String>[];
  final started = <({String sellerId, String body, String? productId})>[];
  Exception? failWith;
  ChatSide? listedSide;
  int sendSerial = 0;

  /// Unread messages per side; reading the newest page clears [ChatSide.customer]'s,
  /// as the server does for the reader.
  final unreadBySide = <ChatSide, int>{};
  int unreadCalls = 0;

  @override
  Future<PagedList<ConversationModel>> conversations(ChatSide side, {int page = 1}) async {
    listedSide = side;
    return PagedList(conversationList, total: conversationList.length);
  }

  @override
  Future<StartedChat> start({
    required String sellerId,
    required String body,
    String? productId,
  }) async {
    if (failWith case final error?) throw error;
    started.add((sellerId: sellerId, body: body, productId: productId));
    return StartedChat(
      conversation: conversation(),
      message: chatMessage('m-start', body: body),
    );
  }

  @override
  Future<ChatMessagePage> messages(String conversationId, {String? beforeId}) async {
    if (beforeId != null) return ChatMessagePage(older, hasBefore: false);
    messagesReads++;
    unreadBySide[ChatSide.customer] = 0;
    return ChatMessagePage(newest, hasBefore: newestHasBefore, blockedBy: blockedBy);
  }

  @override
  Future<ChatMessageModel> send(String conversationId, String body) async {
    if (failWith case final error?) throw error;
    sent.add(body);
    sendSerial++;
    return chatMessage('m9$sendSerial', body: body);
  }

  final sentPhotos = <({String fileName, String body})>[];

  @override
  Future<ChatMessageModel> sendPhoto(
    String conversationId,
    Uint8List bytes,
    String fileName, {
    String body = '',
  }) async {
    if (failWith case final error?) throw error;
    sentPhotos.add((fileName: fileName, body: body));
    return ChatMessageModel(
      id: 'm9${++sendSerial}',
      conversationId: conversationId,
      senderSide: caller,
      body: body,
      productId: null,
      createdAt: DateTime(2026, 12, 25),
      photoUrl: '/media/images/chat/a.jpg',
      photoThumbnailUrl: '/media/images/chat/a-thumb.jpg',
    );
  }

  @override
  Future<int> unread(ChatSide side) async {
    unreadCalls++;
    return unreadBySide[side] ?? 0;
  }

  /// The conversation's block, as the server reports it on every page.
  ChatSide? blockedBy;

  /// The side the fake answers block calls as (the server knows the caller).
  ChatSide caller = .customer;

  /// The live event stream; tests add events, errors or close it.
  StreamController<ChatStreamEvent> changesController = .broadcast();
  int changesListens = 0;
  int messagesReads = 0;

  @override
  Stream<ChatStreamEvent> changes(String conversationId) {
    changesListens++;
    return changesController.stream;
  }

  Future<void> close() => changesController.close();

  @override
  Future<ConversationModel> block(String conversationId) async {
    if (failWith case final error?) throw error;
    blockedBy ??= caller;
    return conversation(blockedBy: blockedBy);
  }

  @override
  Future<ConversationModel> unblock(String conversationId) async {
    if (failWith case final error?) throw error;
    if (blockedBy == caller) blockedBy = null;
    return conversation(blockedBy: blockedBy);
  }
}
