import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_summary_bars.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_vote_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProductReviewsSection extends ConsumerWidget {
  const ProductReviewsSection({
    super.key,
    required this.productId,
    required this.onWriteReview,
    this.onReport,
  });

  final String productId;
  final VoidCallback onWriteReview;

  /// Reports a review by id; null hides the report buttons.
  final ValueChanged<String>? onReport;

  /// The product page starts with these few.
  static const _shownAtFirst = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewsProvider(productId));
    final filtered = !ref.watch(
      productReviewFilterProvider(productId).select((filter) => filter.isEmpty),
    );
    final more = ref.watch(moreReviewsProvider(productId));
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final eligibility = loggedIn ? ref.watch(reviewEligibilityProvider(productId)) : null;
    final access = reviewAccessOf(
      loggedIn: loggedIn,
      checking: eligibility == null || eligibility.isLoading,
      failed: eligibility?.hasError == true,
      eligible: eligibility?.value?.eligible == true,
    );
    return AppInfoPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            context.l10n.verifiedReviews,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _reviewAction(context, ref, access),
              icon: Icon(reviewAccessIcon(access)),
              label: Text(reviewAccessLabel(context.l10n, access)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            reviewAccessMessage(context.l10n, access),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          reviews.when(
            // The chips stay in place while another choice loads.
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, context.l10n),
              onRetry: () => ref.invalidate(reviewsProvider(productId)),
            ),
            data: (page) {
              if (page.items.isEmpty && !filtered) {
                return Text(context.l10n.noReviewsYet);
              }
              return Column(
                crossAxisAlignment: .start,
                children: [
                  if (page.count > 0) ReviewSummaryBars(productId: productId, page: page),
                  if (page.count > 1) ...[
                    ReviewOrderBar(productId: productId),
                    ReviewFilterBar(productId: productId, page: page),
                  ],
                  if (page.items.isEmpty) ...[
                    Text(context.l10n.reviewFilterEmpty),
                    TextButton(
                      onPressed: () =>
                          ref.read(productReviewFilterProvider(productId).notifier).clear(),
                      child: Text(context.l10n.reviewFilterClear),
                    ),
                  ],
                  for (final review in [
                    ...filtered || more.expanded ? page.items : page.items.take(_shownAtFirst),
                    ...more.items,
                  ])
                    ProductReviewTile(
                      customerName: review.customerName,
                      verifiedPurchase: review.verifiedPurchase,
                      rating: review.rating,
                      title: review.title,
                      body: review.body,
                      photoUrls: [for (final photo in review.photos) photo.url],
                      thumbnailUrls: [for (final photo in review.photos) photo.thumbnailUrl],
                      sellerReply: review.sellerReply,
                      reportButtonKey: AppWidgetKeys.reviewReport(review.id),
                      onReport: switch (onReport) {
                        final report? when review.id.isNotEmpty => () => report(review.id),
                        _ => null,
                      },
                      footer: ReviewHelpfulButton(productId: productId, review: review),
                    ),
                  if (!filtered && !more.expanded && page.items.length > _shownAtFirst)
                    Center(
                      child: OutlinedButton.icon(
                        key: AppWidgetKeys.reviewsShowMore,
                        onPressed: () => ref.read(moreReviewsProvider(productId).notifier).expand(),
                        icon: const Icon(Icons.expand_more_rounded),
                        label: Text(context.l10n.reviewsShowMore),
                      ),
                    )
                  else
                    AppLoadMoreFooter(
                      hasMore: more.hasMore,
                      loading: more.loading,
                      failed: more.failed,
                      onLoadMore: () =>
                          ref.read(moreReviewsProvider(productId).notifier).loadMore(),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  VoidCallback? _reviewAction(BuildContext context, WidgetRef ref, ReviewAccess access) {
    return switch (access) {
      .signedOut => () {
        final next = ProductDetailRoute(id: productId).location;
        LoginRoute(next: next).go(context);
      },
      .checking || .locked => null,
      .failed => () => ref.invalidate(reviewEligibilityProvider(productId)),
      .eligible => onWriteReview,
    };
  }
}

/// Whether the signed-in customer may review a product.
enum ReviewAccess { signedOut, checking, failed, locked, eligible }

ReviewAccess reviewAccessOf({
  required bool loggedIn,
  required bool checking,
  required bool failed,
  required bool eligible,
}) {
  if (!loggedIn) return .signedOut;
  if (checking) return .checking;
  if (failed) return .failed;
  return eligible ? .eligible : .locked;
}

IconData reviewAccessIcon(ReviewAccess access) => switch (access) {
  .signedOut => Icons.login_rounded,
  .failed => Icons.refresh_rounded,
  .checking || .locked => Icons.lock_outline_rounded,
  .eligible => Icons.rate_review_outlined,
};

String reviewAccessLabel(AppLocalizations l10n, ReviewAccess access) => switch (access) {
  .signedOut => l10n.reviewSignInToReview,
  .checking => l10n.reviewCheckingPurchase,
  .failed => l10n.reviewCheckAgain,
  .locked => l10n.reviewDeliveredOrdersOnly,
  .eligible => l10n.reviewWriteReview,
};

String reviewAccessMessage(AppLocalizations l10n, ReviewAccess access) => switch (access) {
  .signedOut => l10n.reviewAccessSignedOut,
  .checking => l10n.reviewAccessChecking,
  .failed => l10n.reviewAccessFailed,
  .eligible => l10n.reviewAccessEligible,
  .locked => l10n.reviewAccessLocked,
};

class ProductReviewTile extends StatelessWidget {
  const ProductReviewTile({
    super.key,
    required this.customerName,
    required this.verifiedPurchase,
    required this.rating,
    required this.title,
    required this.body,
    this.photoUrls = const [],
    this.thumbnailUrls = const [],
    this.sellerReply,
    this.onReport,
    this.reportButtonKey,
    this.footer,
  });

  final String customerName;
  final bool verifiedPurchase;
  final int rating;
  final String title;
  final String body;
  final List<String> photoUrls;
  final List<String> thumbnailUrls;

  /// The shop's public reply; null without one.
  final String? sellerReply;

  /// Opens the report dialog; null hides the button.
  final VoidCallback? onReport;
  final Key? reportButtonKey;

  /// Below the review, such as the "helpful" button.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(customerName, style: const TextStyle(fontWeight: .w900)),
              ),
              if (verifiedPurchase)
                Chip(
                  avatar: const Icon(Icons.verified_rounded, size: 16),
                  label: Text(context.l10n.verifiedPurchase),
                ),
              if (onReport case final report?)
                ContentReportButton(key: reportButtonKey, onPressed: report),
            ],
          ),
          Row(
            children: [
              for (int star = 0; star < 5; star++)
                Icon(
                  star < rating ? Icons.star_rounded : Icons.star_border_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(title, style: const TextStyle(fontWeight: .w800)),
          ],
          if (body.isNotEmpty) ...[const SizedBox(height: 4), Text(body)],
          if (thumbnailUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            ReviewPhotoStrip(photoUrls: photoUrls, thumbnailUrls: thumbnailUrls),
          ],
          if (sellerReply case final reply?) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    context.l10n.shopReplyLabel,
                    style: TextStyle(
                      fontWeight: .w800,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  Text(reply),
                ],
              ),
            ),
          ],
          ?footer,
          const Divider(height: 24),
        ],
      ),
    );
  }
}
