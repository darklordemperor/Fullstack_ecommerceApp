/// What a shop answers by itself outside its hours, on its days off and on
/// holiday.
class ChatAutoReplyModel {
  const ChatAutoReplyModel({
    required this.enabled,
    required this.text,
    required this.opens,
    required this.closes,
  });

  factory ChatAutoReplyModel.fromJson(Map<String, dynamic> json) => ChatAutoReplyModel(
    enabled: json['enabled'] == true,
    text: json['text'] as String? ?? '',
    opens: json['opens'] as String? ?? '09:00',
    closes: json['closes'] as String? ?? '18:00',
  );

  static const maxLength = 300;

  final bool enabled;
  final String text;

  /// Times of day in Bangkok, `HH:MM`.
  final String opens;
  final String closes;

  ChatAutoReplyModel switched({required bool on}) =>
      ChatAutoReplyModel(enabled: on, text: text, opens: opens, closes: closes);

  ChatAutoReplyModel withText(String text) =>
      ChatAutoReplyModel(enabled: enabled, text: text, opens: opens, closes: closes);

  ChatAutoReplyModel withHours({String? opens, String? closes}) => ChatAutoReplyModel(
    enabled: enabled,
    text: text,
    opens: opens ?? this.opens,
    closes: closes ?? this.closes,
  );

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'text': text,
    'opens': opens,
    'closes': closes,
  };
}
