/// Domain contract for "this review helped me" votes.
abstract interface class ReviewVoteRepository {
  /// Ids of the product's reviews the signed-in user marked as helpful.
  Future<Set<String>> votedIn(String productId);

  /// Votes, or takes the vote back. The API refuses the user's own review and
  /// reviews of their products (`own_review_vote`).
  Future<void> setHelpful(String reviewId, {required bool helpful});
}
