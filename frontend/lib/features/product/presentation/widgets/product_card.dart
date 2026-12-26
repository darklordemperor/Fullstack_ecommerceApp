import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/opened_product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProductCard extends ConsumerWidget {
  const ProductCard({
    super.key,
    required this.productId,
    required this.name,
    required this.image,
    required this.category,
    required this.price,
    required this.sellerName,
    required this.onTap,
    this.onSellerTap,
    this.heroImage = false,
    this.salePrice,
    this.saleDiscountPercent,
  });

  final String productId;
  final String name;
  final String image;
  final String category;
  final double price;
  final String sellerName;
  final VoidCallback onTap;
  final VoidCallback? onSellerTap;

  /// A running flash sale's price and discount: the card shows the sale
  /// price, the regular price struck through and the discount.
  final double? salePrice;
  final int? saleDiscountPercent;

  /// Flies the image into the product page. Only one card per screen may
  /// show a product, so rails that repeat the main list leave this off.
  final bool heroImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final photo = AppProductImage(image: image, detail: .thumbnail, semanticLabel: name);
    return Card(
      clipBehavior: .antiAlias,
      child: InkWell(
        key: AppWidgetKeys.productCard(productId),
        onTap: () {
          ref
              .read(openedProductProvider.notifier)
              .open(
                ProductPreview(id: productId, name: name, image: image, price: salePrice ?? price),
              );
          onTap();
        },
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: heroImage
                        ? Hero(tag: AppHeroTags.productImage(productId), child: photo)
                        : photo,
                  ),
                  Positioned(
                    left: AppSpace.sm,
                    right: AppSpace.sm,
                    top: AppSpace.sm,
                    child: Row(
                      crossAxisAlignment: .start,
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        // A long category name gives way to the discount.
                        Flexible(child: ProductCategoryBadge(code: category)),
                        if (saleDiscountPercent case final percent?)
                          FlashSaleDiscountBadge(discountPercent: percent),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: .w800),
                  ),
                  AppSpace.gapSm,
                  if (salePrice case final sale?)
                    FlashSalePriceLine(
                      salePrice: sale,
                      regularPrice: price,
                      style: theme.textTheme.titleMedium,
                    )
                  else
                    AppGradientText(
                      price.asCurrency('th_TH'),
                      maxLines: 1,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w900),
                    ),
                  AppSpace.gapXs,
                  Row(
                    children: [
                      Icon(
                        Icons.storefront_rounded,
                        size: AppIconSize.sm,
                        color: colors.onSurfaceVariant,
                      ),
                      AppSpace.gapXs,
                      Expanded(
                        child: InkWell(
                          onTap: onSellerTap,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                sellerName,
                                maxLines: 1,
                                overflow: .ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: onSellerTap == null
                                      ? colors.onSurfaceVariant
                                      : colors.primary,
                                  decoration: onSellerTap == null ? null : .underline,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A category's current name over a product image.
class ProductCategoryBadge extends ConsumerWidget {
  const ProductCategoryBadge({required this.code, super.key});

  final String code;

  // An opaque accent gradient keeps the label legible over any product image,
  // in both themes.
  @override
  Widget build(BuildContext context, WidgetRef ref) => AppBrandSurface(
    accent: true,
    raised: true,
    borderRadius: AppRadius.brPill,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
    child: Text(
      ref.categoryLabel(context, code),
      maxLines: 1,
      overflow: .ellipsis,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: context.visuals.onBrand, fontWeight: .w800),
    ),
  );
}

/// A flash sale's discount, as a small accent pill over a product image.
class FlashSaleDiscountBadge extends StatelessWidget {
  const FlashSaleDiscountBadge({required this.discountPercent, super.key});

  final int discountPercent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBrandSurface(
      accent: true,
      raised: true,
      borderRadius: AppRadius.brPill,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm, vertical: AppSpace.xs),
      child: Semantics(
        label: context.l10n.flashSalePercentOff(discountPercent),
        excludeSemantics: true,
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(Icons.bolt_rounded, size: AppIconSize.sm, color: context.visuals.onBrand),
            Text(
              '-$discountPercent%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: context.visuals.onBrand,
                fontWeight: .w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sale price with the regular price struck through beside it; on a
/// narrow card the regular price wraps under it (the image gives way).
class FlashSalePriceLine extends StatelessWidget {
  const FlashSalePriceLine({
    required this.salePrice,
    required this.regularPrice,
    this.style,
    super.key,
  });

  final double salePrice;
  final double regularPrice;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final regular = regularPrice.asCurrency('th_TH');
    return Wrap(
      spacing: AppSpace.xs,
      crossAxisAlignment: .end,
      children: [
        AppGradientText(
          salePrice.asCurrency('th_TH'),
          maxLines: 1,
          style: style?.copyWith(fontWeight: .w900),
        ),
        Semantics(
          label: context.l10n.flashSaleRegularPrice(regular),
          excludeSemantics: true,
          child: Text(
            regular,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              decoration: .lineThrough,
            ),
          ),
        ),
      ],
    );
  }
}
