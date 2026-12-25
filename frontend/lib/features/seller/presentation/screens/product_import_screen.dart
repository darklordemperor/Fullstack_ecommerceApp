import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/product_import_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Adds many products from a CSV file: choose it, see what it would add and
/// which cells need a fix, then confirm.
class ProductImportScreen extends ConsumerWidget {
  const ProductImportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final import = ref.watch(productImportProvider);
    final result = import.isLoading ? null : import.value;
    final ready = (result?.checkedOnly ?? false) ? result!.products.length : 0;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.productImportTitle)),
      bottomNavigationBar: ready == 0
          ? null
          : AppActionBar(
              child: FilledButton(
                onPressed: () => ref.read(productImportProvider.notifier).addProducts(),
                child: Text(l10n.productImportAdd(ready)),
              ),
            ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(AppSpace.lg),
            sliver: SliverToBoxAdapter(child: ProductImportSteps(busy: import.isLoading)),
          ),
          if (import.isLoading)
            const SliverToBoxAdapter(child: LinearProgressIndicator())
          else if (import.error case final error?)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              sliver: SliverToBoxAdapter(child: ProductImportProblem(friendlyError(error, l10n))),
            )
          else if (result != null)
            ProductImportReview(result),
          const SliverToBoxAdapter(child: AppSpace.gapXl),
        ],
      ),
    );
  }
}

@visibleForTesting
class ProductImportSteps extends ConsumerWidget {
  const ProductImportSteps({super.key, required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AppInfoPanel(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(l10n.productImportHelp),
          AppSpace.gapMd,
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              Builder(
                builder: (buttonContext) => OutlinedButton.icon(
                  onPressed: () => ref
                      .read(productImportProvider.notifier)
                      .shareTemplate(
                        l10n.productImportTemplate,
                        shareOriginForContext(buttonContext),
                      ),
                  icon: const Icon(Icons.table_view_outlined),
                  label: Text(l10n.productImportGetTemplate),
                ),
              ),
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => ref.read(productImportProvider.notifier).chooseFile(),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(l10n.productImportChooseFile),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// What the check found or what was added: refused cells first, because they
/// need the seller, then the products.
@visibleForTesting
class ProductImportReview extends ConsumerWidget {
  const ProductImportReview(this.result, {super.key});

  final ProductImportResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final titles = Theme.of(context).textTheme.titleMedium;
    final locale = ref.watch(moneyLocaleProvider);
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              liveRegion: true,
              child: Text(
                result.checkedOnly
                    ? l10n.productImportReady(result.products.length)
                    : l10n.productImportAdded(result.created),
                style: titles,
              ),
            ),
          ),
        ),
        if (result.errors.isNotEmpty) ...[
          SliverPadding(
            padding: const EdgeInsets.only(left: AppSpace.lg, top: AppSpace.sm, right: AppSpace.lg),
            sliver: SliverToBoxAdapter(
              child: ProductImportProblem(l10n.productImportRefused(result.refusedRows)),
            ),
          ),
          SliverList.builder(
            itemCount: result.errors.length,
            itemBuilder: (context, index) {
              final error = result.errors[index];
              return ListTile(
                title: Text(productImportErrorText(error, l10n)),
                subtitle: Text(
                  error.value.isEmpty
                      ? l10n.productImportRow(error.row)
                      : l10n.joinedFacts(l10n.productImportRow(error.row), error.value),
                  maxLines: 2,
                  overflow: .ellipsis,
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: Divider()),
        ],
        SliverList.builder(
          itemCount: result.products.length,
          itemBuilder: (context, index) {
            final product = result.products[index];
            return ListTile(
              title: Text(product.name, maxLines: 2, overflow: .ellipsis),
              subtitle: Text(
                l10n.joinedFacts(
                  ref.categoryLabel(context, product.category),
                  l10n.stockCount(product.stock),
                ),
              ),
              trailing: Text(product.price.asCurrency(locale)),
            );
          },
        ),
      ],
    );
  }
}

/// A problem with the whole file, or how many lines were refused.
class ProductImportProblem extends StatelessWidget {
  const ProductImportProblem(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.errorContainer, borderRadius: AppRadius.brXl),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colors.onErrorContainer),
            AppSpace.gapSm,
            Expanded(
              child: Text(message, style: TextStyle(color: colors.onErrorContainer)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Why the API refused a cell, in the app's language.
String productImportErrorText(ProductImportError error, AppLocalizations l10n) =>
    switch (error.code) {
      'required' => l10n.productImportRequired(l10n.productImportColumn(error.column)),
      'too_long' => l10n.productImportTooLong(l10n.productImportColumn(error.column)),
      'unknown_category' => l10n.productImportUnknownCategory,
      'invalid_price' => l10n.productImportInvalidPrice,
      'invalid_stock' => l10n.productImportInvalidStock,
      'duplicate_in_file' => l10n.productImportDuplicate,
      'already_in_shop' => l10n.productImportAlreadyInShop,
      'unknown_product' => l10n.productUpdateUnknownProduct,
      'stock_changed' => l10n.productUpdateStockMoved(error.value),
      _ => l10n.productImportOther(l10n.productImportColumn(error.column)),
    };
