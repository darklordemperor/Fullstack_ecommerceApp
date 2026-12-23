import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/seller_review_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_review_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'seller_review_provider.g.dart';

@riverpod
SellerReviewRepository sellerReviewRepository(Ref ref) =>
    SellerReviewRepositoryImpl(ref.watch(dioProvider));

/// Whether the reviews tab shows only reviews that wait for a reply.
@riverpod
class UnrepliedReviewsOnly extends _$UnrepliedReviewsOnly {
  @override
  bool build() => true;

  void show({required bool unrepliedOnly}) => state = unrepliedOnly;
}

/// Reviews of the signed-in seller's products, a page at a time.
@riverpod
class SellerReviews extends _$SellerReviews with PagedListNotifierMixin<ReviewModel> {
  @override
  Future<PagedList<ReviewModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(unrepliedReviewsOnlyProvider)
      ..watch(sellerReviewRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<ReviewModel>> fetchPage(int page) => ref
      .read(sellerReviewRepositoryProvider)
      .reviews(unrepliedOnly: ref.read(unrepliedReviewsOnlyProvider), page: page);

  @override
  Object keyOf(ReviewModel item) => item.id;
}

/// Saves and removes replies, one at a time. The state is whether one runs.
@riverpod
class ReviewReplies extends _$ReviewReplies {
  @override
  bool build() => false;

  /// Returns why it failed; null when the reply was saved.
  Future<Object?> save(ReviewModel review, String text) =>
      _run(review, (reviews) => reviews.reply(review.id, text));

  Future<Object?> remove(ReviewModel review) =>
      _run(review, (reviews) => reviews.removeReply(review.id));

  Future<Object?> _run(
    ReviewModel review,
    Future<void> Function(SellerReviewRepository reviews) action,
  ) async {
    state = true;
    try {
      await action(ref.read(sellerReviewRepositoryProvider));
      if (ref.mounted) {
        ref
          ..invalidate(sellerReviewsProvider)
          ..invalidate(reviewsProvider(review.productId));
      }
      return null;
    } catch (error) {
      return error;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
