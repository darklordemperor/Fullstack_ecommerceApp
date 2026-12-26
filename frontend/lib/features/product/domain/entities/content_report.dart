/// What a user can report. Reporting a question covers its seller answer;
/// a chat message is reported by the other participant of the chat.
enum ContentReportTarget {
  review('review'),
  question('question'),
  chatMessage('chat_message'),
  shopNews('shop_news');

  const ContentReportTarget(this.apiValue);

  final String apiValue;

  static ContentReportTarget fromApi(String value) =>
      values.firstWhere((target) => target.apiValue == value, orElse: () => review);
}

/// Why something was reported, and the reason an admin gives on removal.
enum ContentReportReason {
  spam('spam'),
  offensive('offensive'),
  offTopic('off_topic'),
  personalInfo('personal_info'),
  other('other');

  const ContentReportReason(this.apiValue);

  final String apiValue;

  /// The reason for an API value; unknown values read as [other].
  static ContentReportReason fromApi(String value) =>
      values.firstWhere((reason) => reason.apiValue == value, orElse: () => other);
}

/// Report note limits the API enforces.
abstract final class ContentReportLimits {
  static const noteMaxLength = 500;

  /// "Something else" needs a few words of explanation.
  static const otherNoteMinLength = 10;

  /// Whether [note] is acceptable for [reason].
  static bool noteValid(ContentReportReason reason, String note) {
    final length = note.trim().runes.length;
    if (length > noteMaxLength) return false;
    return reason != .other || length >= otherNoteMinLength;
  }
}

/// A report the user filled in, before it is sent.
class ContentReportDraft {
  const ContentReportDraft({required this.reason, this.note = ''});

  final ContentReportReason reason;
  final String note;
}
