import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_rail.dart';
import 'package:ecommerce_frontend/features/recommendation/presentation/providers/recommendation_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Recommended for you" on the home page. Hidden without suggestions.
class RecommendedForYouSection extends ConsumerWidget {
  const RecommendedForYouSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ProductRail(
    title: context.l10n.recommendedForYou,
    products: ref.watch(recommendationsProvider.select((state) => state.value)) ?? const [],
  );
}

/// What other customers bought with a product, and similar products. A shop
/// owner does not see their own products here.
class RelatedProductsSection extends ConsumerWidget {
  const RelatedProductsSection({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final related = ref.watch(relatedProductsProvider(productId).select((state) => state.value));
    if (related == null) return const SizedBox.shrink();
    final me = ref.watch(authProvider.select((auth) => auth.user?.id));
    List<ProductModel> others(List<ProductModel> products) => [
      for (final product in products)
        if (product.sellerId != me) product,
    ];
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        ProductRail(
          title: context.l10n.boughtTogether,
          products: others(related.boughtTogether),
          margin: .zero,
        ),
        ProductRail(
          title: context.l10n.similarProducts,
          products: others(related.similar),
          margin: .zero,
        ),
      ],
    );
  }
}
