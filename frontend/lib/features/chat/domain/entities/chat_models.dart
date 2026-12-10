/// Which side of a chat the signed-in user is on: the shopper, or the shop
/// answering its customers.
enum ChatSide {
  customer,
  seller;

  static ChatSide fromApi(String? value) => value == 'seller' ? seller : customer;
}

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
  });

  final String id;
  final String customerName;
  final String sellerId;
  final String shopName;

  /// The last message, cut to 120 characters by the server.
  final String lastMessage;
  final ChatSide? lastSenderSide;
  final DateTime? lastMessageAt;
  final int customerUnread;
  final int sellerUnread;

  /// The other party's name as [side] sees it.
  String counterpartName(ChatSide side) => side == ChatSide.seller ? customerName : shopName;

  int unreadFor(ChatSide side) => side == ChatSide.seller ? sellerUnread : customerUnread;

  factory ConversationModel.fromJson(Map<String, dynamic> json) => ConversationModel(
        id: json['id'] as String? ?? '',
        customerName: json['customer_name'] as String? ?? '',
        sellerId: json['seller_id'] as String? ?? '',
        shopName: json['shop_name'] as String? ?? '',
        lastMessage: json['last_message'] as String? ?? '',
        lastSenderSide: switch (json['last_sender_side']) {
          final String side when side.isNotEmpty => ChatSide.fromApi(side),
          _ => null,
        },
        lastMessageAt: DateTime.tryParse(json['last_message_at'] as String? ?? '')?.toLocal(),
        customerUnread: (json['customer_unread'] as num?)?.toInt() ?? 0,
        sellerUnread: (json['seller_unread'] as num?)?.toInt() ?? 0,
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
  });

  final String id;
  final String conversationId;
  final ChatSide senderSide;
  final String body;
  final String? productId;
  final DateTime? createdAt;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) => ChatMessageModel(
        id: json['id'] as String? ?? '',
        conversationId: json['conversation_id'] as String? ?? '',
        senderSide: ChatSide.fromApi(json['sender_side'] as String?),
        body: json['body'] as String? ?? '',
        productId: switch (json['product_id']) {
          final String id when id.isNotEmpty => id,
          _ => null,
        },
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal(),
      );
}

/// A page of messages, oldest first, and whether older ones exist.
class ChatMessagePage {
  const ChatMessagePage(this.items, {required this.hasBefore});

  final List<ChatMessageModel> items;
  final bool hasBefore;

  factory ChatMessagePage.fromJson(Map<String, dynamic> json) => ChatMessagePage(
        (json['items'] as List<dynamic>? ?? const <dynamic>[])
            .map((item) => ChatMessageModel.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList(growable: false),
        hasBefore: json['has_before'] == true,
      );
}

/// What starting a chat returns: the conversation to open.
class StartedChat {
  const StartedChat({required this.conversation, required this.message});

  final ConversationModel conversation;
  final ChatMessageModel message;
}
