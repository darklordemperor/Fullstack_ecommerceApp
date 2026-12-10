import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:material_ui/material_ui.dart';

class ProductCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: AppWidgetKeys.productCard(productId),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: heroImage
                        ? Hero(
                            tag: AppHeroTags.productImage(productId),
                            child: AppProductImage(image: image, semanticLabel: name),
                          )
                        : AppProductImage(image: image, semanticLabel: name),
                  ),
                  Positioned(
                    left: AppSpace.sm,
                    top: AppSpace.sm,
                    // An opaque accent gradient keeps the label legible over any
                    // product image, in both themes.
                    child: AppBrandSurface(
                      accent: true,
                      raised: true,
                      borderRadius: AppRadius.brPill,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.md,
                        vertical: AppSpace.xs,
                      ),
                      child: Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: context.visuals.onBrand,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  if (saleDiscountPercent case final percent?)
                    Positioned(
                      right: AppSpace.sm,
                      top: AppSpace.sm,
                      child: FlashSaleDiscountBadge(discountPercent: percent),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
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
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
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
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: onSellerTap == null
                                      ? colors.onSurfaceVariant
                                      : colors.primary,
                                  decoration: onSellerTap == null ? null : TextDecoration.underline,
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
        label: '${context.l10n.flashSaleTitle} -$discountPercent%',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt_rounded, size: AppIconSize.sm, color: context.visuals.onBrand),
            Text(
              '-$discountPercent%',
              style: theme.textTheme.labelSmall?.copyWith(
                color: context.visuals.onBrand,
                fontWeight: FontWeight.w900,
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
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        AppGradientText(
          salePrice.asCurrency('th_TH'),
          maxLines: 1,
          style: style?.copyWith(fontWeight: FontWeight.w900),
        ),
        Semantics(
          label: context.l10n.flashSaleRegularPrice(regular),
          excludeSemantics: true,
          child: Text(
            regular,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ),
      ],
    );
  }
}
