import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/bundle/presentation/widgets/bundle_offers_section.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/flash_sale_widgets.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_compare_button.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_detail_controls.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_image_gallery.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_reviews_section.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_seller_card.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_specifications.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/restock_alert_control.dart';
import 'package:ecommerce_frontend/features/recommendation/presentation/widgets/recommendation_sections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The variant of [product] with [id], or null when there is none.
ProductVariantModel? productVariantWithId(ProductModel? product, String? id) {
  if (product == null || id == null) return null;
  for (final variant in product.variants) {
    if (variant.id == id) return variant;
  }
  return null;
}

/// Product page content: gallery, price, options, quantity, seller,
/// description and reviews. The screen owns the option and quantity choice.
class ProductDetailBody extends ConsumerWidget {
  const ProductDetailBody({
    super.key,
    required this.productId,
    required this.selectedVariantId,
    required this.quantity,
    required this.onVariantSelected,
    required this.onDecrease,
    required this.onIncrease,
    required this.onWriteReview,
    required this.onSignInRequired,
    required this.onAskQuestion,
    required this.onReportReview,
    required this.onReportQuestion,
  });

  final String productId;
  final String? selectedVariantId;
  final int quantity;
  final ValueChanged<String> onVariantSelected;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onWriteReview;
  final VoidCallback onSignInRequired;
  final VoidCallback onAskQuestion;
  final ValueChanged<String> onReportReview;
  final ValueChanged<String> onReportQuestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(productDetailProvider(productId).select((state) => state.value));
    if (item == null) return const SizedBox.shrink();
    final images = item.images.isEmpty ? [item.mainImage] : item.images;
    final selectedVariant = productVariantWithId(item, selectedVariantId);
    final regularPrice = selectedVariant?.price ?? item.price;
    final displayPrice = item.priceNow(selectedVariant);
    final sale = item.flashSale;
    final displayStock = selectedVariant?.stock ?? item.stock;
    final moneyLocale = ref.watch(moneyLocaleProvider);

    // Each of these loads something of its own.
    final sections = <Widget>[
      ProductSellerCard(productId: item.id, sellerKey: item.sellerId),
      AppInfoPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              context.l10n.description,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 12),
            Text(
              item.description.trim().isEmpty
                  ? context.l10n.noProductDescriptionHasBeenAdded
                  : item.description.trim(),
              style: const TextStyle(height: 1.55),
            ),
          ],
        ),
      ),
      if (item.specifications.isNotEmpty || item.sizeTable != null)
        ProductSpecificationsPanel(product: item),
      ProductReviewsSection(
        productId: item.id,
        onWriteReview: onWriteReview,
        onReport: onReportReview,
      ),
      ProductQuestionsSection(
        productId: item.id,
        onAskQuestion: onAskQuestion,
        onReport: onReportQuestion,
      ),
      BundleOffersSection(productId: item.id),
      RelatedProductsSection(productId: item.id),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        final imageWidth = wide ? constraints.maxWidth * .48 : constraints.maxWidth;
        final detailsWidth = wide ? constraints.maxWidth * .52 : constraints.maxWidth;
        return AppSectionedList(
          padding: const EdgeInsets.only(bottom: 24),
          leading: [
            Flex(
              direction: wide ? .horizontal : .vertical,
              crossAxisAlignment: .start,
              children: [
                SizedBox(
                  width: imageWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: ProductImageGallery(
                      images: images,
                      semanticLabel: item.name,
                      heroTag: AppHeroTags.productImage(item.id),
                      soldOut: displayStock <= 0,
                      shownImage: selectedVariant?.image,
                    ),
                  ),
                ),
                SizedBox(
                  width: detailsWidth,
                  child: Padding(
                    padding: .fromLTRB(16, 12, 16, wide ? 24 : 18),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(
                          item.name,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: .w900),
                        ),
                        const SizedBox(height: 8),
                        AppGradientText(
                          displayPrice.asCurrency(moneyLocale),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: .w900),
                        ),
                        if (sale != null) ...[
                          Semantics(
                            label: context.l10n.flashSaleRegularPrice(
                              regularPrice.asCurrency(moneyLocale),
                            ),
                            excludeSemantics: true,
                            child: Text(
                              regularPrice.asCurrency(moneyLocale),
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                decoration: .lineThrough,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          FlashSaleBanner(
                            discountPercent: sale.discountPercent,
                            endsAt: sale.endsAt,
                            remainingUnits: sale.remainingUnits,
                            soldShare: sale.soldShare,
                            perCustomerLimit: sale.perCustomerLimit,
                          ),
                        ],
                        if (item.quantityDiscount case final discount? when sale == null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              context.l10n.quantityDiscountOffer(
                                discount.minQuantity,
                                discount.discountPercent,
                                discount.priceFor(regularPrice).asCurrency(moneyLocale),
                              ),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: .w800,
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ProductMetaChip(
                              icon: Icons.storefront_outlined,
                              label: item.sellerName,
                              onTap: () =>
                                  SellerProfileRoute(seller: item.sellerId).push<void>(context),
                            ),
                            ProductMetaChip(
                              icon: Icons.inventory_2_outlined,
                              label: displayStock > 0
                                  ? context.l10n.stockCount(displayStock)
                                  : context.l10n.outOfStock,
                            ),
                            ProductMetaChip(
                              icon: Icons.category_outlined,
                              label: ref.categoryLabel(context, item.category),
                              highlighted: true,
                            ),
                            if (item.ratingCount > 0)
                              ProductMetaChip(
                                icon: Icons.star_rounded,
                                label:
                                    '${item.ratingAverage.toStringAsFixed(1)} (${item.ratingCount})',
                                highlighted: true,
                              ),
                            if (item.wishlistCount > 0)
                              ProductMetaChip(
                                icon: Icons.favorite_outline_rounded,
                                label: context.l10n.savedCount(item.wishlistCount),
                              ),
                            if (item.uniqueViewCount > 0)
                              ProductMetaChip(
                                icon: Icons.visibility_outlined,
                                label: context.l10n.viewCount(item.uniqueViewCount),
                              ),
                          ],
                        ),
                        ProductCompareButton(productId: item.id),
                        if (item.variants.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          Text(
                            context.l10n.chooseAnOption,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: .w900),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final option in item.variants)
                                ChoiceChip(
                                  avatar: switch (option.image) {
                                    final photo? => ClipOval(
                                      child: AppProductImage(image: photo, width: 28, height: 28),
                                    ),
                                    null => null,
                                  },
                                  label: Text(
                                    '${option.name} • ${option.price.asCurrency(moneyLocale)}',
                                  ),
                                  selected: selectedVariantId == option.id,
                                  onSelected: option.isAvailable
                                      ? (_) => onVariantSelected(option.id)
                                      : null,
                                ),
                            ],
                          ),
                          if (selectedVariantId == null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                context.l10n.selectAnAvailableOptionBeforePurchasing,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: .w700,
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: 18),
                        if (displayStock > 0)
                          ProductQuantityStepper(
                            value: quantity,
                            canDecrease: quantity > 1,
                            canIncrease: quantity < displayStock && quantity < 99,
                            onDecrease: onDecrease,
                            onIncrease: onIncrease,
                          )
                        else
                          AppInfoPanel(
                            key: AppWidgetKeys.productOutOfStock,
                            child: Column(
                              crossAxisAlignment: .stretch,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.remove_shopping_cart_outlined,
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                    AppSpace.gapMd,
                                    Expanded(child: Text(context.l10n.outOfStockHint)),
                                  ],
                                ),
                                // Alerts are per product: a sold-out size of a
                                // product that still has stock gets no button.
                                if (item.stock <= 0) ...[
                                  AppSpace.gapMd,
                                  RestockAlertControl(
                                    productId: item.id,
                                    onSignInRequired: onSignInRequired,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        if (wide)
                          for (final section in sections) ...[const SizedBox(height: 18), section],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
          itemCount: wide ? 0 : sections.length,
          itemBuilder: (context, index) {
            return OnceReached(child: sections[index]);
          },
        );
      },
    );
  }
}

/// A section further down the page: the list builds it, and so loads its
/// content, when the reader gets near it. It then stays, to not load twice.
@visibleForTesting
class OnceReached extends StatefulWidget {
  const OnceReached({required this.child});

  final Widget child;

  @override
  State<OnceReached> createState() => OnceReachedState();
}

class OnceReachedState extends State<OnceReached> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 18),
      child: widget.child,
    );
  }
}
