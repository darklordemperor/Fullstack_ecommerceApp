import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:flutter/material.dart';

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
  });

  final String productId;
  final String name;
  final String image;
  final String category;
  final double price;
  final String sellerName;
  final VoidCallback onTap;
  final VoidCallback? onSellerTap;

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
                    child: AppProductImage(
                      image: image,
                      semanticLabel: name,
                    ),
                  ),
                  Positioned(
                    left: AppSpace.sm,
                    top: AppSpace.sm,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        // Surface-toned (not hardcoded white) so the badge stays
                        // legible over the image in both light and dark themes.
                        color: colors.surface.withValues(alpha: .92),
                        borderRadius: AppRadius.brPill,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.xs,
                        ),
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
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
                  Text(
                    price.asCurrency('th_TH'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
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
