import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';

/// Domain contract for a shop's replies to reviews of its products.
abstract interface class SellerReviewRepository {
  /// Reviews of the shop's products, newest first.
  Future<PagedList<ReviewModel>> reviews({required bool unrepliedOnly, int page = 1});

  /// Sets or replaces the shop's one public reply.
  Future<void> reply(String reviewId, String text);
  Future<void> removeReply(String reviewId);
}
