/// Which side of a chat the signed-in user is on: the shopper, or the shop
/// answering its customers.
enum ChatSide {
  customer,
  seller;

  static ChatSide fromApi(String? value) => value == 'seller' ? seller : customer;
}

/// What an open chat's live event stream reports: the stream is up, or the
/// conversation changed and should be read again.
enum ChatStreamEvent { connected, changed }

/// A private conversation between one customer and one shop.
class ConversationModel {
  const ConversationModel({
    required this.id,
    required this.customerName,
    required this.sellerId,
    required this.shopName,
    required this.lastMessage,
    required this.lastSenderSide,
    required this.lastMessageAt,
    required this.customerUnread,
    required this.sellerUnread,
    this.blockedBy,
    this.lastPhoto = false,
  });

  final String id;
  final String customerName;
  final String sellerId;
  final String shopName;

  /// The last message, cut to 120 characters by the server.
  final String lastMessage;

  /// The last message is a photo; [lastMessage] is then its text, if any.
  final bool lastPhoto;
  final ChatSide? lastSenderSide;
  final DateTime? lastMessageAt;
  final int customerUnread;
  final int sellerUnread;

  /// The side that blocked the conversation; nobody can write while set.
  final ChatSide? blockedBy;

  /// The other party's name as [side] sees it.
  String counterpartName(ChatSide side) => side == .seller ? customerName : shopName;

  int unreadFor(ChatSide side) => side == .seller ? sellerUnread : customerUnread;

  factory ConversationModel.fromJson(Map<String, dynamic> json) => ConversationModel(
    id: json['id'] as String? ?? '',
    customerName: json['customer_name'] as String? ?? '',
    sellerId: json['seller_id'] as String? ?? '',
    shopName: json['shop_name'] as String? ?? '',
    lastMessage: json['last_message'] as String? ?? '',
    lastPhoto: json['last_photo'] == true,
    lastSenderSide: switch (json['last_sender_side']) {
      final String side when side.isNotEmpty => .fromApi(side),
      _ => null,
    },
    lastMessageAt: .tryParse(json['last_message_at'] as String? ?? '')?.toLocal(),
    customerUnread: (json['customer_unread'] as num?)?.toInt() ?? 0,
    sellerUnread: (json['seller_unread'] as num?)?.toInt() ?? 0,
    blockedBy: switch (json['blocked_by']) {
      final String side when side.isNotEmpty => .fromApi(side),
      _ => null,
    },
  );
}

/// One chat message. [productId] points at the shop's product the customer
/// asked about, when they wrote from a product page.
class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderSide,
    required this.body,
    required this.productId,
    required this.createdAt,
    this.automatic = false,
    this.removed = false,
    this.photoUrl,
    this.photoThumbnailUrl,
  });

  final String id;
  final String conversationId;
  final ChatSide senderSide;
  final String body;
  final String? productId;
  final DateTime? createdAt;

  /// The message's photo at full size and as a thumbnail; null without one.
  final String? photoUrl;
  final String? photoThumbnailUrl;

  /// The shop answered by itself while nobody was there.
  final bool automatic;

  /// An admin removed the message after a report; [body] is then empty.
  final bool removed;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) => ChatMessageModel(
    id: json['id'] as String? ?? '',
    conversationId: json['conversation_id'] as String? ?? '',
    senderSide: .fromApi(json['sender_side'] as String?),
    body: json['body'] as String? ?? '',
    productId: switch (json['product_id']) {
      final String id when id.isNotEmpty => id,
      _ => null,
    },
    createdAt: .tryParse(json['created_at'] as String? ?? '')?.toLocal(),
    automatic: json['automatic'] == true,
    removed: json['removed'] == true,
    photoUrl: (json['photo'] as Map?)?['url'] as String?,
    photoThumbnailUrl: (json['photo'] as Map?)?['thumbnail_url'] as String?,
  );
}

/// A page of messages, oldest first, whether older ones exist, and the
/// conversation's block (repeated so an open chat sees it on its next poll).
class ChatMessagePage {
  const ChatMessagePage(this.items, {required this.hasBefore, this.blockedBy});

  final List<ChatMessageModel> items;
  final bool hasBefore;
  final ChatSide? blockedBy;

  factory ChatMessagePage.fromJson(Map<String, dynamic> json) => ChatMessagePage(
    (json['items'] as List<dynamic>? ?? const <dynamic>[])
        .map((item) => ChatMessageModel.fromJson(.from(item as Map)))
        .toList(growable: false),
    hasBefore: json['has_before'] == true,
    blockedBy: switch (json['blocked_by']) {
      final String side when side.isNotEmpty => .fromApi(side),
      _ => null,
    },
  );
}

/// What starting a chat returns: the conversation to open.
class StartedChat {
  const StartedChat({required this.conversation, required this.message});

  final ConversationModel conversation;
  final ChatMessageModel message;
}
