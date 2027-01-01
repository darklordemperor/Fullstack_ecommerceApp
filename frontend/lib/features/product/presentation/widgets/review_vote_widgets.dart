import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_vote_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// "Helpful (3)": votes for a review and takes the vote back. Signed out it
/// leads to the login page.
class ReviewHelpfulButton extends ConsumerWidget {
  const ReviewHelpfulButton({required this.productId, required this.review, super.key});

  final String productId;
  final ReviewModel review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final votes = loggedIn
        ? ref.watch(helpfulReviewsProvider(productId).select((state) => state.value))
        : null;
    final voted = votes?.mine.contains(review.id) ?? false;
    final count = votes?.countOf(review.id, review.helpfulCount) ?? review.helpfulCount;
    return Semantics(
      toggled: voted,
      child: TextButton.icon(
        key: AppWidgetKeys.reviewHelpful(review.id),
        onPressed: switch ((loggedIn, votes)) {
          (false, _) => () => LoginRoute(
            next: ProductDetailRoute(id: productId).location,
          ).go(context),
          (true, null) => null,
          _ => () => _toggle(context, ref),
        },
        icon: Icon(voted ? Icons.thumb_up_rounded : Icons.thumb_up_outlined),
        label: Text(count == 0 ? l10n.reviewHelpful : l10n.reviewHelpfulCount(count)),
      ),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ref.read(appMessengerProvider);
    try {
      await ref.read(helpfulReviewsProvider(productId).notifier).toggle(review.id);
    } catch (error) {
      if (context.mounted) messenger.show(context, reviewVoteError(l10n, error));
    }
  }
}

/// The message for a refused vote.
String reviewVoteError(AppLocalizations l10n, Object error) => switch (error) {
  DioException(response: Response(data: {'code': 'own_review_vote'})) => l10n.reviewOwnVote,
  _ => friendlyError(error, l10n),
};

/// Chooses which reviews of a product come first.
class ReviewOrderBar extends ConsumerWidget {
  const ReviewOrderBar({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(productReviewOrderProvider(productId));
    return Wrap(
      spacing: AppSpace.sm,
      children: [
        for (final order in ReviewOrder.values)
          ChoiceChip(
            key: AppWidgetKeys.reviewOrder(order.name),
            label: Text(switch (order) {
              .newest => l10n.reviewOrderNewest,
              .helpful => l10n.reviewOrderHelpful,
            }),
            selected: selected == order,
            onSelected: (_) => ref.read(productReviewOrderProvider(productId).notifier).show(order),
          ),
      ],
    );
  }
}

/// Narrows a product's reviews to one number of stars or to those with photos.
/// Offers only what some review has; tapping a chosen chip again undoes it.
class ReviewFilterBar extends ConsumerWidget {
  const ReviewFilterBar({required this.productId, required this.page, super.key});

  final String productId;
  final ReviewPageModel page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final filter = ref.watch(productReviewFilterProvider(productId));
    return Wrap(
      spacing: AppSpace.sm,
      children: [
        for (int stars = 5; stars >= 1; stars--)
          if (page.stars[stars] ?? 0 case final count when count > 0 || filter.stars == stars)
            FilterChip(
              key: AppWidgetKeys.reviewStars(stars),
              label: Text(
                '$stars ★ ($count)',
                semanticsLabel: l10n.reviewFilterStars(stars, count),
              ),
              selected: filter.stars == stars,
              onSelected: (on) => ref
                  .read(productReviewFilterProvider(productId).notifier)
                  .showStars(on ? stars : null),
            ),
        if (page.withPhotos > 0 || filter.photosOnly)
          FilterChip(
            key: AppWidgetKeys.reviewPhotosOnly,
            label: Text(l10n.reviewFilterPhotos(page.withPhotos)),
            selected: filter.photosOnly,
            onSelected: (on) =>
                ref.read(productReviewFilterProvider(productId).notifier).showPhotosOnly(only: on),
          ),
      ],
    );
  }
}
