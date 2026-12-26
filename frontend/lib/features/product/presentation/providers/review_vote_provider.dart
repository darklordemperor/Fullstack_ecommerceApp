import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/review_vote_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/review_vote_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'review_vote_provider.g.dart';

@Riverpod(keepAlive: true)
ReviewVoteRepository reviewVoteRepository(Ref ref) =>
    ReviewVoteRepositoryImpl(ref.watch(dioProvider));

/// The signed-in user's votes on a product's reviews.
class ReviewVotes {
  const ReviewVotes({this.mine = const {}, this.changes = const {}});

  /// Ids of the reviews the user marked as helpful.
  final Set<String> mine;

  /// Votes added (1) or taken back (-1) since the reviews were loaded, whose
  /// counts do not have them yet.
  final Map<String, int> changes;

  /// [loadedCount] with the user's own change since.
  int countOf(String reviewId, int loadedCount) => loadedCount + (changes[reviewId] ?? 0);

  ReviewVotes toggled(String reviewId) {
    final helpful = !mine.contains(reviewId);
    return ReviewVotes(
      mine: {
        for (final id in mine)
          if (id != reviewId) id,
        if (helpful) reviewId,
      },
      changes: {...changes, reviewId: (changes[reviewId] ?? 0) + (helpful ? 1 : -1)},
    );
  }
}

/// Reads the votes with every new list of reviews, and changes them at once:
/// a refused change is taken back and thrown.
@riverpod
class HelpfulReviews extends _$HelpfulReviews {
  @override
  Future<ReviewVotes> build(String productId) async {
    ref.watch(sessionEpochProvider);
    final repository = ref.read(reviewVoteRepositoryProvider);
    await ref.watch(reviewsProvider(productId).future);
    return ReviewVotes(mine: await repository.votedIn(productId));
  }

  Future<void> toggle(String reviewId) async {
    final before = state.value;
    if (before == null) return;
    final after = before.toggled(reviewId);
    state = AsyncData(after);
    try {
      await ref
          .read(reviewVoteRepositoryProvider)
          .setHelpful(reviewId, helpful: after.mine.contains(reviewId));
    } catch (_) {
      // Other votes may have changed since: undo only this one.
      if (ref.mounted) {
        final current = state.value;
        if (current != null) state = AsyncData(current.toggled(reviewId));
      }
      rethrow;
    }
  }
}
