/// Domain contract for the short answers a shop reuses in its chats.
abstract interface class QuickReplyRepository {
  Future<List<String>> replies();

  /// Replaces the whole list; returns it as it was stored.
  Future<List<String>> save(List<String> replies);
}
