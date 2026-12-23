import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_update.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/product_update_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/product_import_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Changes prices and stock of many products: download them as a file, edit
/// it, see every change, then save.
class ProductUpdateScreen extends ConsumerWidget {
  const ProductUpdateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final update = ref.watch(productUpdateProvider);
    final result = update.isLoading ? null : update.value;
    final ready = (result?.checkedOnly ?? false) ? result!.changes.length : 0;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.productUpdateTitle)),
      bottomNavigationBar: ready == 0
          ? null
          : AppActionBar(
              child: FilledButton(
                onPressed: () => ref.read(productUpdateProvider.notifier).save(),
                child: Text(l10n.productUpdateSave(ready)),
              ),
            ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const .all(AppSpace.lg),
            sliver: SliverToBoxAdapter(child: ProductUpdateSteps(busy: update.isLoading)),
          ),
          if (update.isLoading)
            const SliverToBoxAdapter(child: LinearProgressIndicator())
          else if (update.error case final error?)
            SliverPadding(
              padding: const .symmetric(horizontal: AppSpace.lg),
              sliver: SliverToBoxAdapter(child: ProductImportProblem(friendlyError(error, l10n))),
            )
          else if (result != null)
            ProductUpdateReview(result),
          const SliverToBoxAdapter(child: AppSpace.gapXl),
        ],
      ),
    );
  }
}

/// The two files: the one to download and the edited one.
class ProductUpdateSteps extends ConsumerWidget {
  const ProductUpdateSteps({super.key, required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AppInfoPanel(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(l10n.productUpdateHelp),
          AppSpace.gapMd,
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              Builder(
                builder: (buttonContext) => OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => ref
                            .read(productUpdateProvider.notifier)
                            .download(shareOriginForContext(buttonContext)),
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l10n.productUpdateDownload),
                ),
              ),
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => ref.read(productUpdateProvider.notifier).chooseFile(),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(l10n.productUpdateChooseFile),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// What the check found or what was saved: refused cells first, because they
/// need the seller, then every change from old to new.
class ProductUpdateReview extends ConsumerWidget {
  const ProductUpdateReview(this.result, {super.key});

  final ProductUpdateResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(moneyLocaleProvider);
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const .symmetric(horizontal: AppSpace.lg),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              liveRegion: true,
              child: Text(
                result.checkedOnly
                    ? l10n.productUpdateReady(result.changes.length)
                    : l10n.productUpdateSaved(result.updated),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
        if (result.errors.isNotEmpty) ...[
          SliverPadding(
            padding: const .only(left: AppSpace.lg, top: AppSpace.sm, right: AppSpace.lg),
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
                subtitle: Text(l10n.productImportRow(error.row)),
              );
            },
          ),
          const SliverToBoxAdapter(child: Divider()),
        ],
        SliverList.builder(
          itemCount: result.changes.length,
          itemBuilder: (context, index) {
            final change = result.changes[index];
            return ListTile(
              title: Text(change.label, maxLines: 2, overflow: .ellipsis),
              subtitle: Column(
                crossAxisAlignment: .start,
                children: [
                  if (change.newPrice != change.oldPrice)
                    Text(
                      l10n.productUpdatePriceChange(
                        change.oldPrice.asCurrency(locale),
                        change.newPrice.asCurrency(locale),
                      ),
                    ),
                  if (change.newStock != change.oldStock)
                    Text(l10n.productUpdateStockChange(change.oldStock, change.newStock)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
