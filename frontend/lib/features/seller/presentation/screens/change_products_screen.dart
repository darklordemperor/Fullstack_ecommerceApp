import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Changes several of the shop's products at once (`/seller/change-products`):
/// tick them, then hide them, show them or move them to a category.
class ChangeProductsScreen extends ConsumerStatefulWidget {
  const ChangeProductsScreen({super.key});

  /// The most products the API changes in one go.
  static const limit = 100;

  @override
  ConsumerState<ChangeProductsScreen> createState() => _ChangeProductsScreenState();
}

class _ChangeProductsScreenState extends ConsumerState<ChangeProductsScreen> {
  final _chosen = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final products = ref.watch(sellerProductsProvider);
    final busy = ref.watch(
      sellerProductMutationProvider.select((state) => state.operation != null),
    );
    final page = products.value;
    final ready = _chosen.isNotEmpty && !busy;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.changeProductsTitle)),
      bottomNavigationBar: page == null || page.items.isEmpty
          ? null
          : AppActionBar(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Text(l10n.shopSectionChosen(_chosen.length, ChangeProductsScreen.limit)),
                  AppSpace.gapSm,
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.sm,
                    children: [
                      FilledButton.tonal(
                        key: AppWidgetKeys.changeProductsHide,
                        onPressed: ready ? () => _change(hidden: true) : null,
                        child: Text(l10n.hideProduct),
                      ),
                      FilledButton.tonal(
                        key: AppWidgetKeys.changeProductsShow,
                        onPressed: ready ? () => _change(hidden: false) : null,
                        child: Text(l10n.showProduct),
                      ),
                      FilledButton.tonal(
                        key: AppWidgetKeys.changeProductsCategory,
                        onPressed: ready ? _move : null,
                        child: Text(l10n.changeProductsMove),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      body: switch (page) {
        null when products.hasError => AppErrorState(
          message: friendlyError(products.error!, l10n),
          onRetry: () => ref.invalidate(sellerProductsProvider),
        ),
        null => const Center(child: CircularProgressIndicator()),
        _ when page.items.isEmpty => AppEmptyState(
          icon: Icons.add_business_outlined,
          title: l10n.noProductsYet,
          message: l10n.createYourFirstProductToStart,
        ),
        _ => ListView.builder(
          itemCount: page.items.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              final shown = [
                for (final product in page.items.take(ChangeProductsScreen.limit)) product.id,
              ];
              return CheckboxListTile(
                key: AppWidgetKeys.changeProductsAll,
                value: _chosen.containsAll(shown),
                title: Text(
                  l10n.changeProductsAll(shown.length),
                  style: const TextStyle(fontWeight: .w700),
                ),
                onChanged: busy ? null : (_) => _toggleAll(shown),
              );
            }
            if (index > page.items.length) {
              return AppLoadMoreFooter(
                hasMore: page.hasMore,
                loading: page.loadingMore,
                failed: page.loadMoreFailed,
                onLoadMore: () => unawaited(ref.read(sellerProductsProvider.notifier).loadMore()),
              );
            }
            final product = page.items[index - 1];
            final ticked = _chosen.contains(product.id);
            final full = !ticked && _chosen.length >= ChangeProductsScreen.limit;
            return ChangeProductRow(
              key: AppWidgetKeys.changeProduct(product.id),
              product: product,
              ticked: ticked,
              onToggle: busy || full ? null : () => _toggle(product.id),
            );
          },
        ),
      },
    );
  }

  void _toggle(String id) =>
      setState(() => _chosen.contains(id) ? _chosen.remove(id) : _chosen.add(id));

  void _toggleAll(List<String> shown) => setState(() {
    final all = _chosen.containsAll(shown);
    _chosen.clear();
    if (!all) _chosen.addAll(shown);
  });

  Future<void> _move() async {
    final context = this.context;
    final categories = ref.read(productCategoriesProvider);
    final language = Localizations.localeOf(context).languageCode;
    final category = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'change-products-category'),
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.changeProductsMove),
        children: [
          for (final category in categories)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, category.code),
              child: Text(category.name(language)),
            ),
        ],
      ),
    );
    if (category != null && context.mounted) await _change(category: category);
  }

  Future<void> _change({bool? hidden, String? category}) async {
    final context = this.context;
    final messenger = ref.read(appMessengerProvider);
    final changed = await ref
        .read(sellerProductMutationProvider.notifier)
        .changeMany([..._chosen], hidden: hidden, category: category);
    if (!context.mounted) return;
    if (changed == null) {
      final error = ref.read(sellerProductMutationProvider).error;
      messenger.show(
        context,
        friendlyError(error ?? StateError('Unable to change products'), context.l10n),
      );
      return;
    }
    setState(_chosen.clear);
    messenger.show(context, context.l10n.changeProductsDone(changed));
  }
}

/// A product to tick, with its category and whether it is hidden.
@visibleForTesting
class ChangeProductRow extends ConsumerWidget {
  const ChangeProductRow({
    super.key,
    required this.product,
    required this.ticked,
    required this.onToggle,
  });

  final ProductModel product;
  final bool ticked;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.categoryLabel(context, product.category);
    return CheckboxListTile(
      value: ticked,
      title: Text(product.name),
      subtitle: Text(
        product.hidden
            ? context.l10n.joinedFacts(category, context.l10n.productHiddenLabel)
            : category,
      ),
      onChanged: onToggle == null ? null : (_) => onToggle!(),
    );
  }
}
