import 'dart:async';
import 'dart:math';

import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/home_banner.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/home_banner_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The marketplace's banners to scroll sideways; they never move by
/// themselves. Shows nothing without any, or while the customer looks for
/// something of their own.
class HomeBannerRail extends ConsumerWidget {
  const HomeBannerRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners = ref.watch(homeBannersProvider.select((state) => state.value)) ?? const [];
    final looking =
        ref.watch(categoryProvider) != null ||
        ref.watch(searchProvider.select((search) => search.isNotEmpty));
    if (banners.isEmpty || looking) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = min<double>(constraints.maxWidth - 2 * AppSpace.lg, 420);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.lg),
          child: SizedBox(
            height: 132 * max(1, MediaQuery.textScalerOf(context).scale(1)),
            child: ListView.separated(
              key: AppWidgetKeys.homeBanners,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              scrollDirection: .horizontal,
              itemCount: banners.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpace.md),
              itemBuilder: (_, index) => SizedBox(
                width: width,
                child: HomeBannerCard(banner: banners[index]),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One banner; a tap opens what it is about.
@visibleForTesting
class HomeBannerCard extends ConsumerWidget {
  const HomeBannerCard({super.key, required this.banner});

  final HomeBanner banner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final text = banner.text(language);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: .antiAlias,
      color: theme.colorScheme.primaryContainer,
      child: InkWell(
        onTap: banner.link == .none ? null : () => _open(context, ref),
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.md),
                child: Column(
                  mainAxisAlignment: .center,
                  crossAxisAlignment: .start,
                  children: [
                    Flexible(
                      child: Text(
                        banner.title(language),
                        maxLines: 2,
                        overflow: .ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: .w900,
                        ),
                      ),
                    ),
                    if (text.isNotEmpty) ...[
                      AppSpace.gapXs,
                      Flexible(
                        child: Text(
                          text,
                          maxLines: 2,
                          overflow: .ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (banner.image.isNotEmpty) AppProductImage(image: banner.image, width: 132),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, WidgetRef ref) {
    switch (banner.link) {
      case .none:
        return;
      case .product:
        unawaited(ProductDetailRoute(id: banner.linkValue).push<void>(context));
      case .shop:
        unawaited(SellerProfileRoute(seller: banner.linkValue).push<void>(context));
      case .category:
        ref.read(categoryProvider.notifier).set(banner.linkValue);
        ref.read(productPageProvider.notifier).set(1);
    }
  }
}
