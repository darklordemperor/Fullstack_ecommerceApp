import 'dart:math';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_details.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_comparison_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The chosen products beside each other (`/compare`): price, rating, stock
/// and options. The table scrolls sideways when it is wider than the screen.
class ProductCompareScreen extends ConsumerWidget {
  const ProductCompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chosen = ref.watch(productComparisonProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(l10n.compareTitle),
        actions: [
          if (chosen.isNotEmpty)
            IconButton(
              tooltip: l10n.compareClear,
              onPressed: () => ref.read(productComparisonProvider.notifier).clear(),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: chosen.isEmpty
          ? AppEmptyState(
              icon: Icons.compare_arrows_rounded,
              title: l10n.compareEmptyTitle,
              message: l10n.compareEmptyBody,
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.md),
              child: SingleChildScrollView(
                scrollDirection: .horizontal,
                child: ComparisonTable(productIds: chosen),
              ),
            ),
    );
  }
}

/// One column per product. A product that could not be loaded keeps its
/// column, so that it can still be taken out.
class ComparisonTable extends ConsumerWidget {
  const ComparisonTable({super.key, required this.productIds});

  final List<String> productIds;

  /// One price, or the lowest and highest of the variants on sale.
  static String _priceText(ProductModel product, String locale) {
    final prices = [
      for (final variant in product.variants)
        if (variant.active) product.priceNow(variant),
    ]..sort();
    if (prices.isEmpty) return product.priceNow().asCurrency(locale);
    final (low, high) = (prices.first, prices.last);
    return low == high
        ? low.asCurrency(locale)
        : '${low.asCurrency(locale)} – ${high.asCurrency(locale)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(moneyLocaleProvider);
    final theme = Theme.of(context);
    final columns = [for (final id in productIds) ref.watch(productDetailProvider(id))];
    // Every fact a shop gave, once, however its name is written.
    final specifications = <String, String>{};
    for (final product in columns) {
      for (final item in product.value?.specifications ?? const <ProductSpecification>[]) {
        specifications.putIfAbsent(item.name.toLowerCase(), () => item.name);
      }
    }
    // Larger text needs wider columns, or every word would break.
    final width = min(MediaQuery.textScalerOf(context).scale(150), 260.0);

    TableRow row(String label, String Function(ProductModel product) value) => TableRow(
      children: [
        for (final product in columns)
          Padding(
            padding: const EdgeInsets.all(AppSpace.sm),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(switch (product.value) {
                  final loaded? => value(loaded),
                  null => '–',
                }, style: const TextStyle(fontWeight: .w700)),
              ],
            ),
          ),
      ],
    );

    return Table(
      defaultColumnWidth: FixedColumnWidth(width),
      border: TableBorder(
        horizontalInside: BorderSide(color: theme.colorScheme.outlineVariant),
        verticalInside: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      children: [
        TableRow(
          children: [
            for (final (index, product) in columns.indexed)
              ComparedProductHeader(
                key: AppWidgetKeys.comparedProduct(productIds[index]),
                productId: productIds[index],
                name: product.value?.name ?? (product.hasError ? l10n.compareNotLoaded : ''),
                image: product.value?.mainImage,
              ),
          ],
        ),
        row(l10n.price, (product) => _priceText(product, locale)),
        row(
          l10n.compareRating,
          (product) => product.ratingCount == 0
              ? l10n.compareNoRating
              : '★ ${product.ratingAverage.toStringAsFixed(1)} (${product.ratingCount})',
        ),
        row(
          l10n.compareStock,
          (product) => product.stock > 0 ? l10n.stockCount(product.stock) : l10n.outOfStock,
        ),
        row(l10n.compareOptions, (product) {
          final names = [
            for (final variant in product.variants)
              if (variant.active) variant.name,
          ];
          return names.isEmpty ? '–' : names.join(', ');
        }),
        row(l10n.category, (product) => ref.categoryLabel(context, product.category)),
        row(l10n.compareShop, (product) => product.sellerName),
        for (final name in specifications.values)
          row(name, (product) => product.specification(name) ?? '–'),
      ],
    );
  }
}

/// A compared product's photo and name, which open it, and a way out of the
/// comparison.
class ComparedProductHeader extends ConsumerWidget {
  const ComparedProductHeader({
    super.key,
    required this.productId,
    required this.name,
    required this.image,
  });

  final String productId;
  final String name;
  final String? image;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.all(AppSpace.sm),
    child: Column(
      crossAxisAlignment: .start,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            tooltip: context.l10n.compareRemove(name),
            onPressed: () => ref.read(productComparisonProvider.notifier).toggle(productId),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        InkWell(
          onTap: () => ProductDetailRoute(id: productId).push<void>(context),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              if (image case final image?)
                AppProductImage(image: image, width: 120, height: 120)
              else
                const SizedBox.square(dimension: 120),
              AppSpace.gapSm,
              Text(name, style: const TextStyle(fontWeight: .w900)),
            ],
          ),
        ),
      ],
    ),
  );
}
