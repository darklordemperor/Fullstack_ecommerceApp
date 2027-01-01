import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_reviews_section.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_review_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Reviews of the shop's products, with the shop's one public reply to each.
class SellerReviewsTab extends ConsumerWidget {
  const SellerReviewsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final unrepliedOnly = ref.watch(unrepliedReviewsOnlyProvider);
    final reviews = ref.watch(sellerReviewsProvider);
    // Kept alive while the tab shows, so a running save is not cut off.
    final busy = ref.watch(reviewRepliesProvider);
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.md, top: AppSpace.sm, right: AppSpace.md),
          child: Wrap(
            spacing: AppSpace.sm,
            children: [
              for (final (label, value) in [
                (l10n.sellerReviewsUnreplied, true),
                (l10n.sellerReviewsAll, false),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: unrepliedOnly == value,
                  onSelected: (_) =>
                      ref.read(unrepliedReviewsOnlyProvider.notifier).show(unrepliedOnly: value),
                ),
            ],
          ),
        ),
        Expanded(
          child: reviews.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, l10n),
              onRetry: () => ref.invalidate(sellerReviewsProvider),
            ),
            data: (page) => page.items.isEmpty
                ? AppEmptyState(
                    icon: Icons.reviews_outlined,
                    title: l10n.sellerReviewsTab,
                    message: unrepliedOnly ? l10n.noUnrepliedReviews : l10n.noSellerReviews,
                  )
                : AppSectionedList(
                    padding: const EdgeInsets.all(AppSpace.md),
                    itemCount: page.items.length,
                    itemBuilder: (context, index) {
                      final review = page.items[index];
                      return SellerReviewCard(
                        review: review,
                        onReply: busy ? null : () => _reply(context, ref, review),
                        onRemove: busy ? null : () => _remove(context, ref, review),
                      );
                    },
                    trailing: [
                      AppLoadMoreFooter(
                        hasMore: page.hasMore,
                        loading: page.loadingMore,
                        failed: page.loadMoreFailed,
                        onLoadMore: () => ref.read(sellerReviewsProvider.notifier).loadMore(),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _reply(BuildContext context, WidgetRef ref, ReviewModel review) async {
    final l10n = context.l10n;
    final text = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'reply-to-review'),
      builder: (_) => ProductTextEntryDialog(
        title: review.sellerReply == null ? l10n.replyToReview : l10n.editReply,
        label: l10n.replyFieldLabel,
        minLength: 2,
        maxLength: 1000,
        initialText: review.sellerReply ?? '',
      ),
    );
    if (text == null || !context.mounted) return;
    final error = await ref.read(reviewRepliesProvider.notifier).save(review, text);
    if (!context.mounted) return;
    ref
        .read(appMessengerProvider)
        .show(context, error == null ? l10n.replySaved : friendlyError(error, l10n));
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, ReviewModel review) async {
    final l10n = context.l10n;
    final error = await ref.read(reviewRepliesProvider.notifier).remove(review);
    if (!context.mounted) return;
    ref
        .read(appMessengerProvider)
        .show(context, error == null ? l10n.replyRemoved : friendlyError(error, l10n));
  }
}

/// One review with the product it is about and the reply buttons.
class SellerReviewCard extends StatelessWidget {
  const SellerReviewCard({
    required this.review,
    required this.onReply,
    required this.onRemove,
    super.key,
  });

  final ReviewModel review;

  /// Null while another reply is being saved.
  final VoidCallback? onReply;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final replied = review.sellerReply != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            if (review.productName case final name?)
              Text(
                name,
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
              ),
            ProductReviewTile(
              customerName: review.customerName,
              verifiedPurchase: review.verifiedPurchase,
              rating: review.rating,
              title: review.title,
              body: review.body,
              photoUrls: [for (final photo in review.photos) photo.url],
              thumbnailUrls: [for (final photo in review.photos) photo.thumbnailUrl],
              sellerReply: review.sellerReply,
            ),
            OverflowBar(
              alignment: .end,
              spacing: AppSpace.sm,
              children: [
                if (replied) TextButton(onPressed: onRemove, child: Text(l10n.removeReply)),
                TextButton(
                  key: AppWidgetKeys.sellerReplyToReview(review.id),
                  onPressed: onReply,
                  child: Text(replied ? l10n.editReply : l10n.replyToReview),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
