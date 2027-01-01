import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The average of a product's reviews and how many gave each number of stars.
/// Tapping a bar shows only those reviews; tapping it again shows all.
class ReviewSummaryBars extends ConsumerWidget {
  const ReviewSummaryBars({required this.productId, required this.page, super.key});

  final String productId;
  final ReviewPageModel page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final selected = ref.watch(
      productReviewFilterProvider(productId).select((filter) => filter.stars),
    );
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Wrap(
          crossAxisAlignment: .center,
          spacing: AppSpace.sm,
          children: [
            Text(
              page.average.toStringAsFixed(1),
              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: .w900),
            ),
            Icon(Icons.star_rounded, color: theme.colorScheme.primary),
            Text(l10n.reviewCount(page.count)),
          ],
        ),
        if (page.count > 1 && page.stars.isNotEmpty)
          for (int stars = 5; stars >= 1; stars--)
            ReviewStarsBar(
              key: AppWidgetKeys.reviewStars(stars),
              stars: stars,
              count: page.stars[stars] ?? 0,
              total: page.count,
              selected: selected == stars,
              onTap: () => ref
                  .read(productReviewFilterProvider(productId).notifier)
                  .showStars(selected == stars ? null : stars),
            ),
        AppSpace.gapSm,
      ],
    );
  }
}

@visibleForTesting
class ReviewStarsBar extends StatelessWidget {
  const ReviewStarsBar({
    required this.stars,
    required this.count,
    required this.total,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final int stars;
  final int count;
  final int total;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = TextStyle(fontWeight: selected ? .w900 : .w500);
    // Nothing to show for a rating nobody gave.
    final enabled = count > 0 || selected;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: context.l10n.reviewFilterStars(stars, count),
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: .circular(AppSpace.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
          child: Row(
            spacing: AppSpace.sm,
            children: [
              Text('$stars ★', style: style),
              Expanded(
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : count / total,
                  minHeight: 8,
                  borderRadius: .circular(4),
                  color: colors.primary,
                  backgroundColor: colors.surfaceContainerHighest,
                ),
              ),
              Text('$count', style: style),
              if (selected) Icon(Icons.close_rounded, size: 18, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
